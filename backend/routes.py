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
from utils.leaf_check import looks_like_plant
from database.crud import save_prediction

logger = logging.getLogger("agriai.routes")

router = APIRouter()

predictor = Predictor()
knowledge = DiseaseKnowledge()

# Below this, the model itself isn't confident enough for the result to be
# worth trusting - the classifier still has to pick *something* out of its
# 38 known classes even for a bad/ambiguous photo, so a low top score is
# the clearest remaining signal something's off.
# Note: Model was trained on PlantVillage dataset (centered leaves, plain backgrounds).
# Real-world photos often have lower confidence due to background complexity.
MIN_PREDICTION_CONFIDENCE = 45.0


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

    # The classifier below has no "not a leaf" class - it will confidently
    # force ANY image into one of its 38 known crop/disease buckets. Catch
    # obviously non-plant photos before wasting inference on them / showing
    # the user a bogus diagnosis.
    if looks_like_plant(image, debug=True):
        logger.info("[predict] Image passed leaf detection check")
    else:
        logger.warning(f"[predict] Image failed leaf detection check for {file.filename}")
        raise HTTPException(
            status_code=422,
            detail="This image does not appear to contain a plant leaf. "
                   "Please upload a clear photo of a single leaf from your plant with good lighting and focus.",
        )

    # Measure inference time
    start = time.perf_counter()

    result = predictor.predict(image)
    elapsed = (time.perf_counter() - start) * 1000

    logger.info(f"[predict] Prediction result: crop={result['crop']}, disease={result['disease']}, confidence={result['confidence']:.1f}%")

    if result["confidence"] < MIN_PREDICTION_CONFIDENCE:
        logger.warning(f"[predict] Confidence too low: {result['confidence']:.1f}% < {MIN_PREDICTION_CONFIDENCE}%")
        raise HTTPException(
            status_code=422,
            detail=f"The system could not identify a crop or disease with sufficient confidence ({result['confidence']:.1f}%). "
                   "Tips for better results:\n"
                   "1. Use a single leaf, not multiple leaves or whole plant\n"
                   "2. Keep the leaf centered and in sharp focus\n"
                   "3. Avoid cluttered backgrounds - use a plain surface if possible\n"
                   "4. Ensure good, even lighting without harsh shadows\n"
                   "5. The model works best with photos similar to the training data (PlantVillage dataset)",
        )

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