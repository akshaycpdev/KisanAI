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

    # Get top-3 predictions
    predictions = predictor.predict(image, top_k=3)
    elapsed = (time.perf_counter() - start) * 1000

    # Use the top prediction
    result = predictions[0]
    top3_confidences = [p["confidence"] for p in predictions]

    logger.info(f"[predict] Top-3 predictions: {top3_confidences}")

    # Check if the model is uncertain or image is not a recognizable leaf
    gap = result["confidence"] - (predictions[1]["confidence"] if len(predictions) > 1 else 0)
    if result["confidence"] < MIN_PREDICTION_CONFIDENCE or (gap < 8.0 and result["confidence"] < 65.0):
        logger.warning(f"[predict] Model uncertain or non-leaf: confidence={result['confidence']:.1f}%, gap={gap:.1f}%")
        result["low_confidence"] = True
        result["warning"] = "Image is unclear, blurry, or does not contain a recognizable crop leaf. Please hold the camera 15-20cm away from an affected leaf in steady daylight."
        result["crop"] = "Unknown / Non-Crop"
        result["disease"] = "Unclear / Non-Leaf Image"
        info = {
            "description": "The AI model is uncertain about this image. It does not match standard foliar patterns for any of the 14 supported agricultural crops.",
            "symptoms": ["No identifiable crop leaf symptoms"],
            "treatment": ["No chemical treatment needed. Retake a focused photo of a crop leaf."],
            "prevention": ["Ensure the crop leaf is centered and clearly focused in good lighting."],
        }
    elif result["disease"].lower() == "healthy":
        result["low_confidence"] = False
        result["warning"] = None
        info = {
            "description": f"This {result['crop']} leaf is healthy with normal green pigmentation and no visible foliar lesions.",
            "symptoms": ["Normal, healthy leaf tissue"],
            "treatment": ["No treatment required. Continue regular irrigation and balanced NPK nutrition."],
            "prevention": ["Maintain routine crop monitoring and field sanitation."],
        }
    else:
        result["low_confidence"] = False
        result["warning"] = None
        # Get disease information from knowledge base
        info = knowledge.get(
            result["crop"],
            result["disease"],
        )

    # Merge prediction with knowledge base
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