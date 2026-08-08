import json
import logging
import os

import httpx

from config import settings

logger = logging.getLogger("agriai.market_service")

# data.gov.in "Current Daily Price of Various Commodities from Various
# Markets (Mandi)" resource - this is the live Agmarknet feed.
AGMARKNET_URL = "https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070"


class MarketService:

    BASE_DIR = os.path.dirname(os.path.dirname(__file__))
    # Local snapshot of the same resource, used only as a fallback when the
    # live API is unreachable, rate-limited, or no key is configured - so
    # the endpoint degrades gracefully instead of hard-failing.
    FALLBACK_FILE = os.path.join(BASE_DIR, "data", "market_prices.json")

    @staticmethod
    def _load_fallback_records() -> list[dict]:
        try:
            with open(MarketService.FALLBACK_FILE, encoding="utf-8") as f:
                data = json.load(f)
            return data.get("records", [])
        except (OSError, json.JSONDecodeError) as e:
            logger.error(f"[market_service] failed to load fallback snapshot: {e}")
            return []

    @staticmethod
    async def _fetch_live_records(crop: str, state: str | None) -> list[dict] | None:
        """Calls the live Agmarknet API. Returns None if it couldn't be reached
        (missing key, network error, bad response) so the caller can fall back."""
        if not settings.AGMARKNET_API_KEY:
            logger.warning("[market_service] AGMARKNET_API_KEY not set, skipping live fetch.")
            return None

        params = {
            "api-key": settings.AGMARKNET_API_KEY,
            "format": "json",
            "limit": 100,
            "filters[commodity]": crop,
        }
        if state:
            params["filters[state]"] = state

        try:
            # Separate connect/read timeouts, with more headroom on the read
            # side - on a cold-started or CPU-busy instance (e.g. still
            # loading the torch model), a flat 10s budget can be blown by
            # scheduling delay alone before the request even reaches
            # data.gov.in, which then falls back to cached data even though
            # the key/API are fine (as verified manually with curl).
            timeout = httpx.Timeout(connect=10.0, read=20.0, write=10.0, pool=10.0)
            async with httpx.AsyncClient(timeout=timeout) as client:
                response = await client.get(AGMARKNET_URL, params=params)
                response.raise_for_status()
                data = response.json()
            return data.get("records", [])
        except (httpx.HTTPError, ValueError) as e:
            # httpx's own timeout exceptions (ConnectTimeout, ReadTimeout,
            # etc.) commonly stringify to an EMPTY string - str(e) alone
            # can silently show nothing useful in logs. Always include the
            # exception type so failures are actually diagnosable.
            logger.warning(
                "[market_service] live Agmarknet fetch failed (%s), "
                "falling back to cached data: %s",
                type(e).__name__,
                e or "<no message>",
            )
            return None

    @staticmethod
    def _summarize(crop: str, state: str | None, records: list[dict], live: bool) -> dict:
        filtered = [
            r for r in records
            if crop.lower() in r.get("commodity", "").lower()
        ]

        if state:
            filtered = [
                r for r in filtered
                if state.lower() == r.get("state", "").lower()
            ]

        if not filtered:
            return {"message": "No market data found.", "live": live}

        prices = []
        for r in filtered:
            try:
                prices.append(float(r.get("modal_price", 0)))
            except (TypeError, ValueError):
                continue

        if not prices:
            return {"message": "No valid price data found.", "live": live}

        return {
            "commodity": crop,
            "state": state,
            "average_price": round(sum(prices) / len(prices), 2),
            "highest_price": max(prices),
            "lowest_price": min(prices),
            "markets": filtered[:10],
            "live": live,
        }

    @staticmethod
    async def get_prices(crop: str, state: str | None = None) -> dict:
        """Live mandi prices for `crop` (optionally filtered by `state`).

        Tries the live Agmarknet/data.gov.in API first. If that fails for
        any reason (no key configured, network issue, rate limit, bad
        response), falls back to the last local snapshot so the app still
        gets an answer - the response's `live` flag tells the caller which
        one it got.
        """
        records = await MarketService._fetch_live_records(crop, state)

        # `records` is None only when the live fetch itself failed (no key,
        # network error, bad response) - see _fetch_live_records. An empty
        # list [] means the live call succeeded but simply found nothing,
        # which is still "live" data and should NOT be silently swapped for
        # the cached snapshot (that would mislabel fallback data as live).
        if records is None:
            records = MarketService._load_fallback_records()
            live = False
        else:
            live = True

        return MarketService._summarize(crop, state, records, live)