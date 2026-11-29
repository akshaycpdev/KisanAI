import logging
import sys
from pathlib import Path

from fastapi import APIRouter, UploadFile, File, HTTPException
from PIL import Image
import io
import time

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from inference import Predictor
from schemas import PredictionResponse
from knowledge import DiseaseKnowledge
from utils.image_utils import validate_upload, bytes_to_image
from database.crud import save_prediction

logger = logging.getLogger("agriai.routes")

router = APIRouter()

predictor = Predictor()
knowledge = DiseaseKnowledge()

# Minimum confidence threshold to prevent false/hallucinated disease predictions.
# If confidence falls below 55% or prediction gap is ambiguous, we classify the image
# as "Unclear / Non-Leaf Image" instead of returning a fake disease.
MIN_PREDICTION_CONFIDENCE = 55.0


@router.get("/health")
def health():
    return {
        "status": "ok",
        "model": "loaded",
    }


@router.post("/predict", response_model=PredictionResponse)
async def predict(file: UploadFile = File(...)):
    logger.info(f"[predict] Received file: {file.filename} (type: {file.content_type})")

    # Read uploaded file
    contents = await file.read()
    logger.info(f"[predict] Read {len(contents)} bytes")

    # Validate content-type and size
    try:
        validate_upload(file, contents)
        logger.info("[predict] Image validation passed")
    except HTTPException as e:
        logger.error(f"[predict] Validation failed: {e.detail}")
        raise

    # Open image safely
    try:
        image = bytes_to_image(contents).convert("RGB")
        logger.info(f"[predict] Image opened successfully: {image.size} pixels")
    except HTTPException as e:
        logger.error(f"[predict] Failed to open image: {e.detail}")
        raise

    # Measure inference time
    start = time.perf_counter()

    # Run two-stage detailed leaf validation & inference
    details = predictor.predict_detailed(image, top_k=3)
    predictions = details["top_predictions"]
    elapsed = (time.perf_counter() - start) * 1000

    is_valid_crop = details["is_valid_crop"]
    top_pred = predictions[0]

    logger.info(
        f"[predict] Evaluated image: valid={is_valid_crop}, cropped={details.get('was_cropped', False)}, "
        f"crop={details['top_crop']} ({details['top_crop_prob']}%), "
        f"logit={details['max_logit']}, norm={details['feat_norm']}, "
        f"plant_frac={details['plant_fraction']}"
    )

    if not is_valid_crop:
        logger.warning(
            f"[predict] Rejected non-leaf or non-crop image: "
            f"reason={details['rejection_reason']}, "
            f"top_pred={top_pred['crop']}/{top_pred['disease']} ({top_pred['confidence']}%)"
        )
        result = {
            "crop": "Unknown / Non-Crop",
            "disease": "Unclear / Non-Leaf Image",
            "confidence": 0.0,
            "low_confidence": True,
            "warning": (
                f"Non-crop or unrecognized object detected ({details['rejection_reason']}). "
                "Please hold the camera 15-20cm away from an affected crop leaf in steady daylight."
            ),
            "description": (
                "The AI model detected a non-plant object, vehicle, or non-crop surface. "
                "KISANAI strictly analyzes agricultural crop leaves to prevent false reports."
            ),
            "symptoms": ["No identifiable crop leaf foliar symptoms."],
            "treatment": ["No chemical treatment needed. This is not an agricultural crop leaf."],
            "prevention": ["Ensure the crop leaf is centered and clearly focused in good lighting."],
        }
    elif top_pred["disease"].lower() == "healthy":
        result = {
            "crop": top_pred["crop"],
            "disease": top_pred["disease"],
            "confidence": top_pred["confidence"],
            "low_confidence": False,
            "warning": None,
            "description": f"This {top_pred['crop']} leaf is healthy with normal green pigmentation and no visible foliar lesions.",
            "symptoms": ["Normal, healthy leaf tissue"],
            "treatment": ["No treatment required. Continue regular irrigation and balanced NPK nutrition."],
            "prevention": ["Maintain routine crop monitoring and field sanitation."],
        }
    else:
        result = {
            "crop": top_pred["crop"],
            "disease": top_pred["disease"],
            "confidence": top_pred["confidence"],
            "low_confidence": False,
            "warning": None,
        }
        # Get disease information from knowledge base
        info = knowledge.get(
            result["crop"],
            result["disease"],
        )
        result.update(info)

    # Add inference time and top-3 predictions
    result["inference_ms"] = round(elapsed, 2)
    result["top_predictions"] = predictions

    try:
        save_prediction(
            crop=result["crop"],
            disease=result["disease"],
            confidence=result["confidence"],
            inference_ms=result["inference_ms"],
            filename=file.filename,
        )
    except Exception:
        logger.exception(
            "[prediction_history] failed to save prediction "
            "(filename=%r, content_type=%r)",
            file.filename,
            file.content_type,
        )

    return PredictionResponse(**result)