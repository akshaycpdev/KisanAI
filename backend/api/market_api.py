from fastapi import APIRouter

from models.market_request import MarketRequest
from services.market_service import MarketService

router = APIRouter(
    prefix="/market",
    tags=["Market Prices"],
)

@router.post("/price")
def get_market_price(request: MarketRequest):
    prices = MarketService.get_prices(
        crop=request.crop,
        state=request.state,
    )

    return prices