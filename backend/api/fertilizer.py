from fastapi import APIRouter

from models.fertilizer_request import FertilizerRequest
from services.fertilizer_service import FertilizerService

router = APIRouter(
    prefix="/fertilizer",
    tags=["Fertilizer"]
)

@router.post("/recommend")
def recommend(request: FertilizerRequest):

    return FertilizerService.recommend(
        request.crop,
        request.disease,
        request.soil,
    )