import os
import json
import httpx
from fastapi import APIRouter

router = APIRouter()

# API configuration
AGMARKNET_URL = "https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070"
AGMARKNET_API_KEY = os.getenv("AGMARKNET_API_KEY")


# Example request model
from pydantic import BaseModel

class MarketPriceRequest(BaseModel):
    commodity: str
    state: str | None = None

@router.post("/market/price")
async def get_market_price(body: MarketPriceRequest):

    params = {
        "api-key": AGMARKNET_API_KEY,
        "format": "json",
        "limit": 50,
        "filters[commodity]": body.commodity,
    }

    if body.state:
        params["filters[state]"] = body.state

    async with httpx.AsyncClient() as client:
        response = await client.get(AGMARKNET_URL, params=params)
        response.raise_for_status()
        data = response.json()

    records = data.get("records", [])

    return {
        "commodity": body.commodity,
        "state": body.state,
        "count": len(records),
        "markets": records
    }


class MarketService:

    BASE_DIR = os.path.dirname(os.path.dirname(__file__))
    FILE = os.path.join(BASE_DIR, "data", "market_prices.json")

    @staticmethod
    def get_prices(crop: str, state: str = None):

        with open(MarketService.FILE, encoding="utf-8") as f:
            data = json.load(f)

        records = data.get("records", [])

        # Filter by crop name
        filtered = [
            r for r in records
            if crop.lower() in r.get("commodity", "").lower()
        ]

        # Filter by state if provided
        if state:
            filtered = [
                r for r in filtered
                if state.lower() == r.get("state", "").lower()
            ]

        if not filtered:
            return {"message": "No market data found."}

        # Convert prices to float safely
        prices = []
        for r in filtered:
            try:
                prices.append(float(r.get("modal_price", 0)))
            except ValueError:
                continue

        if not prices:
            return {"message": "No valid price data found."}

        return {
            "commodity": crop,
            "state": state,
            "average_price": round(sum(prices) / len(prices), 2),
            "highest_price": max(prices),
            "lowest_price": min(prices),
            "markets": filtered[:10]
        }