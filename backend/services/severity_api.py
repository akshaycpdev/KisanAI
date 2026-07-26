from fastapi import APIRouter, UploadFile, File

router = APIRouter()

@router.post("/severity")
async def predict_severity(file: UploadFile = File(...)):

    # Temporary values
    return {
        "severity": "Moderate",
        "confidence": 91.6,
        "recommendation": "Spray fungicide within 24 hours."
    }