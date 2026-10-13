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

# Lower threshold to accept real-world leaf photos. The model was trained on
# PlantVillage dataset which has very controlled images. Real photos have
# complex backgrounds and variable lighting, so confidence will be lower.
MIN_PREDICTION_CONFIDENCE = 15.0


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

    result = predictor.predict(image)
    elapsed = (time.perf_counter() - start) * 1000

    logger.info(f"[predict] Prediction result: crop={result['crop']}, disease={result['disease']}, confidence={result['confidence']:.1f}%")

    if result["confidence"] < MIN_PREDICTION_CONFIDENCE:
        logger.warning(f"[predict] Confidence too low: {result['confidence']:.1f}% < {MIN_PREDICTION_CONFIDENCE}%")
        # Log but still return the result with a warning
        result["low_confidence"] = True

    # Get disease information
    info = knowledge.get(
        result["crop"],
        result["disease"],
    )

    # Merge prediction with knowledge base
    result.update(info)

    # Add inference time
    result["inference_ms"] = round(elapsed, 2)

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