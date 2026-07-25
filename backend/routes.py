import sys
from pathlib import Path

from fastapi import APIRouter, UploadFile, File, HTTPException
from PIL import Image
import io
import time

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from backend.inference import Predictor
from backend.schemas import PredictionResponse
from backend.knowledge import DiseaseKnowledge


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

    # existing validation...

    # Validate file type
    if not file.filename.lower().endswith(
        (".jpg", ".jpeg", ".png")
    ):
        raise HTTPException(
            status_code=400,
            detail="Only JPG and PNG images are supported.",
        )
    # Read uploaded file
    contents = await file.read()

    # Validate file size (10 MB max)
    if len(contents) > 10 * 1024 * 1024:
        raise HTTPException(
            status_code=400,
            detail="Image exceeds 10 MB.",
        )

    # Open image safely
    try:
        image = Image.open(io.BytesIO(contents)).convert("RGB")
    except Exception:
        raise HTTPException(
            status_code=400,
            detail="Invalid image file.",
        )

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

    return PredictionResponse(**result)