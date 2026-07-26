from fastapi import APIRouter, UploadFile, File

router = APIRouter()

@router.post("/severity")
async def predict_severity(file: UploadFile = File(...)):
    return {
        "severity": "Moderate",
        "confidence": 82.5,
        "recommendation": "Apply the recommended treatment and monitor the crop."
    }