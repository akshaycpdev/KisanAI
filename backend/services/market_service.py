import asyncio
import json
import logging
import os
import time
from typing import Optional, List, Dict

import httpx

from config import settings

logger = logging.getLogger("agriai.market_service")

# data.gov.in "Current Daily Price of Various Commodities from Various
# Markets (Mandi)" resource - this is the live Agmarknet feed.
AGMARKNET_URL = "https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070"

# Crops shown as quick-search chips in the app (market_prices_screen.dart) -
# these are the ones worth keeping warm in the background cache below.
COMMON_CROPS = ["Rice", "Wheat", "Onion", "Potato", "Tomato", "Maize", "Sugarcane"]

# How often to refresh each cached crop, and how long a cache entry stays
# usable before we stop trusting it as "live".
REFRESH_INTERVAL_SECONDS = 15 * 60
CACHE_MAX_AGE_SECONDS = 2 * 60 * 60


class MarketService:

    BASE_DIR = os.path.dirname(os.path.dirname(__file__))
    # Local snapshot of the same resource, used only as a fallback when the
    # live API is unreachable, rate-limited, or no key is configured - so
    # the endpoint degrades gracefully instead of hard-failing.
    FALLBACK_FILE = os.path.join(BASE_DIR, "data", "market_prices.json")

    # crop.lower() -> {"records": [...], "fetched_at": epoch_seconds}
    # Populated by the background refresh loop started in main.py's startup
    # hook (MarketService.start_background_refresh). This is what lets
    # get_prices() answer instantly for popular crops instead of blocking
    # the user's request on a live call that has proven unreliable from
    # Render's network (consistent ReadTimeouts even at 20s+, despite the
    # key and the API itself being fine - confirmed working via direct curl).
    _cache: Dict[str, Dict] = {}

    @staticmethod
    def _load_fallback_records() -> List[Dict]:
        try:
            with open(MarketService.FALLBACK_FILE, encoding="utf-8") as f:
                data = json.load(f)
            return data.get("records", [])
        except (OSError, json.JSONDecodeError) as e:
            logger.error(f"[market_service] failed to load fallback snapshot: {e}")
            return []

    @staticmethod
    async def _fetch_live_records(
        crop: str, state: Optional[str], timeout_seconds: float = 20.0
    ) -> Optional[List[Dict]]:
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
            timeout = httpx.Timeout(
                connect=10.0, read=timeout_seconds, write=10.0, pool=10.0
            )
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
                "[market_service] live Agmarknet fetch failed (%s) for %r, "
                "falling back to cached data: %s",
                type(e).__name__,
                crop,
                e or "<no message>",
            )
            return None

    @staticmethod
    async def _refresh_one(crop: str) -> None:
        # Generous timeout here on purpose - this runs in the background
        # with nobody waiting on it, so it's fine to let a slow upstream
        # response actually complete instead of giving up at 20s.
        records = await MarketService._fetch_live_records(crop, None, timeout_seconds=45.0)
        if records is not None:
            MarketService._cache[crop.lower()] = {
                "records": records,
                "fetched_at": time.time(),
            }
            logger.info(
                "[market_service] background refresh OK for %r (%d records).",
                crop, len(records),
            )

    @staticmethod
    async def _background_refresh_loop() -> None:
        while True:
            for crop in COMMON_CROPS:
                try:
                    await MarketService._refresh_one(crop)
                except Exception:
                    logger.exception(
                        "[market_service] background refresh crashed for %r", crop
                    )
                # Small gap between crops so we're not firing them all at
                # once - kinder to the upstream API and to this instance.
                await asyncio.sleep(5)
            await asyncio.sleep(REFRESH_INTERVAL_SECONDS)

    @staticmethod
    def start_background_refresh() -> None:
        """Call once from the FastAPI startup hook (see main.py)."""
        asyncio.create_task(MarketService._background_refresh_loop())
        logger.info(
            "[market_service] background market-price refresh started for: %s",
            ", ".join(COMMON_CROPS),
        )

    @staticmethod
    def ingest_records(crop: str, records: List[Dict]) -> None:
        """Populate the cache from an external source (the GitHub Actions
        relay hitting /market/ingest), for use when Render's own network
        can't reach api.data.gov.in directly. Marked the same as a normal
        background-refresh result, so get_prices() serves it as live."""
        MarketService._cache[crop.lower()] = {
            "records": records,
            "fetched_at": time.time(),
        }
        logger.info(
            "[market_service] ingested %d record(s) for %r via relay.",
            len(records), crop,
        )

    @staticmethod
    def _summarize(crop: str, state: Optional[str], records: List[Dict], live: bool) -> Dict:
        from datetime import datetime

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

        # Parse arrival dates to find today's records and this month's records
        today = datetime.utcnow()
        today_str = today.strftime("%d/%m/%Y")
        current_month = today.month
        current_year = today.year

        today_records = []
        month_records = []
        for r in filtered:
            arrival = r.get("arrival_date", "")
            try:
                d = datetime.strptime(arrival, "%d/%m/%Y")
                if d.month == current_month and d.year == current_year:
                    month_records.append(r)
                if arrival == today_str:
                    today_records.append(r)
            except (ValueError, TypeError):
                pass

        # If no today/month records found (e.g. fallback snapshot), treat all as current
        if not today_records:
            today_records = filtered
        if not month_records:
            month_records = filtered

        def extract_prices(recs: List[Dict]) -> List[float]:
            out = []
            for r in recs:
                try:
                    out.append(float(r.get("modal_price", 0)))
                except (TypeError, ValueError):
                    pass
            return out

        all_prices = extract_prices(filtered)
        today_prices = extract_prices(today_records)
        month_prices = extract_prices(month_records)

        if not all_prices:
            return {"message": "No valid price data found.", "live": live}

        return {
            "commodity": crop,
            "state": state,
            "average_price": round(sum(all_prices) / len(all_prices), 2),
            "highest_price": max(all_prices),
            "lowest_price": min(all_prices),
            # Today's average modal price across all markets
            "today_price": round(sum(today_prices) / len(today_prices), 2) if today_prices else None,
            # Monthly range (lowest min_price and highest max_price in this month)
            "monthly_lowest": min(
                float(r.get("min_price", r.get("modal_price", 0))) for r in month_records
            ) if month_records else None,
            "monthly_highest": max(
                float(r.get("max_price", r.get("modal_price", 0))) for r in month_records
            ) if month_records else None,
            "markets": filtered[:10],
            "live": live,
        }

    @staticmethod
    async def get_prices(crop: str, state: Optional[str] = None) -> Dict:
        """Live mandi prices for `crop` (optionally filtered by `state`).

        Order of preference:
          1. The background-refreshed cache (instant, no user-facing wait) -
             covers COMMON_CROPS, refreshed every REFRESH_INTERVAL_SECONDS.
          2. A direct live call, for crops not in that cache (state-filtered
             queries, or anything outside COMMON_CROPS) - best effort, may
             time out on a slow upstream connection.
          3. The last local snapshot, so the app always gets an answer.

        The response's `live` flag tells the caller which of these it got.
        """
        cache_key = crop.lower()
        cached = MarketService._cache.get(cache_key)
        if (
            cached is not None
            and state is None  # cache only holds unfiltered-by-state results
            and (time.time() - cached["fetched_at"]) <= CACHE_MAX_AGE_SECONDS
        ):
            return MarketService._summarize(crop, state, cached["records"], live=True)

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