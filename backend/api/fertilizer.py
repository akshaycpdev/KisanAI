import json

from fastapi import APIRouter

from models.fertilizer_request import FertilizerRequest
from services.fertilizer_service import FertilizerService
from database.crud import save_fertilizer_query

router = APIRouter(
    prefix="/fertilizer",
    tags=["Fertilizer"]
)

@router.post("/recommend")
def recommend(request: FertilizerRequest):

    result = FertilizerService.recommend(
        request.crop,
        request.disease,
        request.soil,
    )

    try:
        save_fertilizer_query(
            crop=request.crop,
            disease=request.disease,
            soil=request.soil,
            result_json=json.dumps(result),
        )
    except Exception as db_error:
        print(f"[fertilizer_queries] failed to save: {db_error}")

    return result
