from fastapi import APIRouter

from models.scheme_request import SchemeRequest
from services.scheme_service import SchemeService

router = APIRouter()


@router.get("/schemes")
def get_schemes(search: str = ""):

    if search:
        return SchemeService.search(search)

    return SchemeService.get_all()


@router.post("/schemes/recommend")
def recommend_schemes(request: SchemeRequest):

    return SchemeService.recommend(
        crop=request.crop,
        state=request.state,
    )