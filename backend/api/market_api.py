import json

from fastapi import APIRouter

from models.market_request import MarketRequest
from services.market_service import MarketService
from database.crud import save_market_query

router = APIRouter(
    prefix="/market",
    tags=["Market Prices"],
)

@router.post("/price")
async def get_market_price(request: MarketRequest):
    prices = await MarketService.get_prices(
        crop=request.commodity,
        state=request.state,
    )

    try:
        save_market_query(
            commodity=request.commodity,
            state=request.state,
            district=request.district,
            market=request.market,
            result_json=json.dumps(prices),
        )
    except Exception as db_error:
        print(f"[market_queries] failed to save: {db_error}")

    return prices