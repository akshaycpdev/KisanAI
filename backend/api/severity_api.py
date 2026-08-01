from fastapi import APIRouter, UploadFile, File

from database.crud import save_severity

router = APIRouter()

@router.post("/severity")
async def predict_severity(file: UploadFile = File(...)):
    result = {
        "severity": "Moderate",
        "confidence": 82.5,
        "recommendation": "Apply the recommended treatment and monitor the crop.",
    }

    try:
        save_severity(
            severity=result["severity"],
            confidence=result["confidence"],
            recommendation=result["recommendation"],
            filename=file.filename,
        )
    except Exception as db_error:
        print(f"[severity_history] failed to save: {db_error}")

    return result
