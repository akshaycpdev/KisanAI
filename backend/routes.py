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


@router.get("/health")
def health():
    return {
        "status": "ok",
        "model": "loaded",
    }


@router.post("/predict", response_model=PredictionResponse)
async def predict(file: UploadFile = File(...)):
    print("Filename:", file.filename)
    print("Content-Type:", file.content_type)

    # Read uploaded file
    contents = await file.read()

    # Validate content-type and size
    validate_upload(file, contents)

    # Open image safely
    image = bytes_to_image(contents).convert("RGB")

    # Measure inference time
    start = time.perf_counter()

    result = predictor.predict(image)

    elapsed = (time.perf_counter() - start) * 1000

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