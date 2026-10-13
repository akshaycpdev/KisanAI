import json
import time
from typing import List, Dict

import httpx
from fastapi import APIRouter, Header, HTTPException
from pydantic import BaseModel

from config import settings
from models.market_request import MarketRequest
from services.market_service import MarketService, AGMARKNET_URL
from database.crud import save_market_query

router = APIRouter(
    prefix="/market",
    tags=["Market Prices"],
)


class IngestPayload(BaseModel):
    crop: str
    records: List[Dict]


@router.post("/ingest")
async def ingest_market_data(
    payload: IngestPayload,
    x_ingest_secret: str = Header(None, alias="X-Ingest-Secret"),
):
    """
    Receives live market data pushed by the GitHub Actions relay (which
    fetches from Agmarknet using a runner IP, since Render's own network
    can't reach it - see /market/debug-fetch). Auth'd with a shared
    secret so this can't be used to poison the cache by randoms.
    """
    if not settings.INGEST_SECRET or x_ingest_secret != settings.INGEST_SECRET:
        raise HTTPException(status_code=403, detail="Invalid or missing ingest secret.")

    MarketService.ingest_records(payload.crop, payload.records)
    return {"status": "ok", "crop": payload.crop, "count": len(payload.records)}


@router.get("/debug-fetch")
async def debug_fetch():
    """
    TEMPORARY diagnostic endpoint - hit this in a browser once deployed to
    see exactly what happens when Render's own network tries to reach
    Agmarknet (timeout vs. connection error vs. success vs. blocked/429).
    Remove this route once the market-price issue is resolved.
    """
    key_present = bool(settings.AGMARKNET_API_KEY)
    key_preview = (
        f"{settings.AGMARKNET_API_KEY[:6]}...{settings.AGMARKNET_API_KEY[-4:]}"
        if key_present else None
    )

    result = {
        "key_present_on_render": key_present,
        "key_preview": key_preview,
    }

    params = {
        "api-key": settings.AGMARKNET_API_KEY,
        "format": "json",
        "limit": 3,
        "filters[commodity]": "Rice",
    }

    start = time.monotonic()
    try:
        timeout = httpx.Timeout(connect=10.0, read=15.0, write=10.0, pool=10.0)
        async with httpx.AsyncClient(timeout=timeout) as client:
            response = await client.get(AGMARKNET_URL, params=params)
        elapsed = round(time.monotonic() - start, 2)
        result["outcome"] = "response_received"
        result["status_code"] = response.status_code
        result["elapsed_seconds"] = elapsed
        try:
            data = response.json()
            result["record_count"] = len(data.get("records", []))
            result["sample"] = data.get("records", [])[:1]
        except ValueError:
            result["body_preview"] = response.text[:500]
    except httpx.TimeoutException as e:
        result["outcome"] = "timeout"
        result["exception_type"] = type(e).__name__
        result["elapsed_seconds"] = round(time.monotonic() - start, 2)
    except httpx.HTTPError as e:
        result["outcome"] = "http_error"
        result["exception_type"] = type(e).__name__
        result["message"] = str(e) or "<no message>"
        result["elapsed_seconds"] = round(time.monotonic() - start, 2)
    except Exception as e:
        result["outcome"] = "unexpected_error"
        result["exception_type"] = type(e).__name__
        result["message"] = str(e) or "<no message>"
        result["elapsed_seconds"] = round(time.monotonic() - start, 2)

    return result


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