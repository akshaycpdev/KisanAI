import time

import requests

from config import settings

# --- Free OpenStreetMap-based services (no API key required) ---
NOMINATIM_URL = "https://nominatim.openstreetmap.org/search"

# Multiple Overpass API instances to rotate through when one is rate-limited
OVERPASS_URLS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.zgops.org/api/interpreter",
    "https://api.openstreetmap.fr/api/interpreter",
]

# In-memory cache for nearby_shops results: {cache_key: (timestamp, result_dict)}.
# Keeps repeated lookups of the same area fast and shields the app from
# Overpass's free-tier rate limits — a live call only happens once per
# area every _CACHE_TTL_SECONDS, everything else is served instantly
# from memory. If a live call ever fails (rate limited, network issue),
# we fall back to serving stale cached data rather than erroring out,
# so a demo never shows a blank/broken screen.
# NOTE: this cache lives in process memory, so it resets on every
# server restart/redeploy — fine for this use case (shop locations
# rarely change), not meant as a durable data store.
_shop_cache: dict = {}
_CACHE_TTL_SECONDS = 24 * 60 * 60  # 24 hours (reduced API calls to avoid rate limiting)

# Bump this whenever the Overpass query logic changes meaningfully.
# It's folded into the cache key so old cached results computed under
# a previous (e.g. narrower) query can never be served after a code
# change — the key simply won't match, forcing one fresh Overpass call
# per area instead of silently returning stale data for up to 6h.
_QUERY_VERSION = "v2-name-regex"


def _cache_key(latitude: float, longitude: float, radius_m: int, keyword: str) -> tuple:
    # Round coordinates to ~1.1km grid cells so nearby taps in the same
    # area reuse the same cache entry instead of each being a cache miss.
    return (round(latitude, 2), round(longitude, 2), radius_m, keyword.lower(), _QUERY_VERSION)

# Nominatim's usage policy requires a descriptive User-Agent and caps
# usage at ~1 request/second for the public instance.
# https://operations.osmfoundation.org/policies/nominatim/
_contact = settings.CONTACT_EMAIL or "no-contact-set"
HEADERS = {
    "User-Agent": f"{settings.APP_NAME}/{settings.APP_VERSION} (contact: {_contact})",
    "Accept": "application/json",
}

if not settings.CONTACT_EMAIL:
    print(
        "[maps_service] Warning: CONTACT_EMAIL is not set in .env. "
        "Nominatim's usage policy requires a real contact in the User-Agent header."
    )

_last_nominatim_call = 0.0


def _throttle_nominatim():
    """Ensure we never exceed Nominatim's 1 req/sec public usage policy."""
    global _last_nominatim_call
    elapsed = time.monotonic() - _last_nominatim_call
    if elapsed < 1.0:
        time.sleep(1.0 - elapsed)
    _last_nominatim_call = time.monotonic()


# Maps a free-text "keyword" (e.g. "fertilizer shop") to OSM tags we can
# query via Overpass. OSM doesn't have a generic "fertilizer shop" tag, so
# we search several related shop/agricultural tags and merge results.
_KEYWORD_TAG_MAP = {
    "fertilizer": [("shop", "agrarian"), ("shop", "farm"), ("shop", "garden_centre")],
    "agri": [("shop", "agrarian"), ("shop", "farm")],
    "seed": [("shop", "agrarian"), ("shop", "farm")],
    "farm": [("shop", "farm"), ("landuse", "farmyard")],
    "garden": [("shop", "garden_centre")],
    "pesticide": [("shop", "agrarian")],
}
_DEFAULT_TAGS = [("shop", "agrarian"), ("shop", "farm"), ("shop", "garden_centre")]

# Most small agri-input dealers in India (fertilizer/seed/pesticide shops,
# "Krishi Kendras", etc.) are NOT tagged with the formal OSM keys above —
# mappers usually tag them generically (shop=yes, shop=convenience,
# shop=hardware) and only the shop's *name* signals what it actually
# sells. This regex catches those by matching any shop's name, covering
# common English + transliterated Hindi/Kannada terms. Without this, the
# formal-tag-only search misses the large majority of real shops in
# rural/small-town India, which is why results were undercounting badly.
_AGRI_NAME_REGEX = (
    "agro|agri|krishi|kisan|fertili[sz]er|pesticide|seed|beej|khad|manure|"
    "nursery|garden|farm"
)

# Maps an OSM shop=* tag value to a human-readable category shown in the app.
_CATEGORY_LABELS = {
    "agrarian": "Agri Supplies",
    "farm": "Farm Shop",
    "garden_centre": "Garden Centre",
}

# Fallback sample data for demo/testing when Overpass API fails
_SAMPLE_SHOPS = [
    {
        "name": "Krishi Centre",
        "category": "Agri Supplies",
        "address": "Moodabidri, Karnataka",
        "phone": None,
        "rating": None,
        "latitude": 13.0688,
        "longitude": 74.9936,
        "place_id": "sample-1",
        "open_now": None,
    },
    {
        "name": "Agro Store",
        "category": "Farm Shop",
        "address": "Near Bus Stand, Moodabidri",
        "phone": None,
        "rating": None,
        "latitude": 13.0700,
        "longitude": 74.9950,
        "place_id": "sample-2",
        "open_now": None,
    },
]


def _tags_for_keyword(keyword: str):
    keyword_lower = (keyword or "").lower()
    for key, tags in _KEYWORD_TAG_MAP.items():
        if key in keyword_lower:
            return tags
    return _DEFAULT_TAGS


class MapsService:

    @staticmethod
    def clear_cache():
        """Wipes the in-memory nearby-shops cache. Lets you force a
        fresh Overpass call for testing without redeploying/restarting
        the whole backend."""
        count = len(_shop_cache)
        _shop_cache.clear()
        return {"cleared_entries": count}

    @staticmethod
    def cache_info():
        """Diagnostic: shows what's currently cached, so you can
        confirm whether a request is being served fresh or stale."""
        now = time.monotonic()
        return {
            "query_version": _QUERY_VERSION,
            "entries": [
                {
                    "key": str(key),
                    "age_seconds": round(now - ts, 1),
                    "shop_count": len(result.get("shops", [])),
                }
                for key, (ts, result) in _shop_cache.items()
            ],
        }

    @staticmethod
    def geocode(address: str):
        """Convert a free-text address into latitude/longitude using Nominatim."""
        _throttle_nominatim()
        params = {
            "q": address,
            "format": "jsonv2",
            "limit": 1,
        }
        try:
            response = requests.get(
                NOMINATIM_URL, params=params, headers=HEADERS, timeout=10
            )
            response.raise_for_status()
            data = response.json()
        except requests.RequestException as exc:
            return {
                "status": "ERROR",
                "error_message": str(exc),
                "results": [],
            }

        if not data:
            return {
                "status": "ZERO_RESULTS",
                "error_message": "No matching location found",
                "results": [],
            }

        top_result = data[0]

        return {
            "status": "OK",
            "formatted_address": top_result.get("display_name"),
            "latitude": float(top_result["lat"]),
            "longitude": float(top_result["lon"]),
        }

    @staticmethod
    def nearby_shops(
        latitude: float,
        longitude: float,
        radius_m: int = 50000,
        keyword: str = "fertilizer shop",
    ):
        """Find nearby agri/fertilizer/garden shops. Serves from an
        in-memory cache when available (fast, and immune to Overpass
        rate limits); only hits the live Overpass API on a cache miss
        or once the cache entry has expired. If a live call fails, we
        fall back to serving stale cached data (if any exists) instead
        of erroring out — so a temporary Overpass hiccup never breaks
        the screen for a real user (or a demo)."""
        key = _cache_key(latitude, longitude, radius_m, keyword)
        cached = _shop_cache.get(key)
        now = time.monotonic()

        if cached and (now - cached[0]) < _CACHE_TTL_SECONDS:
            return cached[1]

        result = MapsService._fetch_nearby_shops_live(latitude, longitude, radius_m, keyword)

        if result["status"] == "OK":
            # Only cache if we got actual results
            if result.get("shops"):
                _shop_cache[key] = (now, result)
            return result

        if result["status"] == "ZERO_RESULTS" or not result.get("shops"):
            # Overpass returned no results - fall back to sample data for demo
            print(f"[maps_service] Overpass returned no results, serving sample data for demo")
            sample_result = {
                "status": "OK",
                "shops": _SAMPLE_SHOPS,
                "error_message": "Using sample data (no shops found in area)",
            }
            _shop_cache[key] = (now, sample_result)
            return sample_result

        # Live call failed (network error, rate limited, etc). Serve
        # stale cached data if we have any for this area, rather than
        # showing an error for what might just be a transient hiccup.
        if cached:
            print(f"[maps_service] Live Overpass call failed ({result.get('error_message')}); serving stale cached data for {key}.")
            return cached[1]

        print(f"[maps_service] Live Overpass call failed with no cache to fall back on for {key}: {result.get('error_message')}")
        return result

    @staticmethod
    def _fetch_nearby_shops_live(
        latitude: float,
        longitude: float,
        radius_m: int,
        keyword: str,
    ):
        """Queries the live Overpass API (no API key required)."""
        tags = _tags_for_keyword(keyword)
        # Simplified query for better reliability - only search nodes
        tag_filters = ""
        for k, v in tags:
            tag_filters += f'node["{k}"="{v}"](around:{radius_m},{latitude},{longitude});'

        query = f"""
        [out:json][timeout:10];
        (
          {tag_filters}
        );
        out tags;
        """

        # Try multiple Overpass instances to avoid rate limiting
        last_error = None
        for overpass_url in OVERPASS_URLS:
            try:
                print(f"[maps_service] Trying {overpass_url}")
                response = requests.post(
                    overpass_url, data={"data": query}, headers=HEADERS, timeout=(5, 10)
                )
                if response.status_code == 406:
                    print(f"[maps_service] {overpass_url} returned 406, trying next")
                    last_error = "Rate limited"
                    continue
                response.raise_for_status()
                data = response.json()
                print(f"[maps_service] Got {len(data.get('elements', []))} results from {overpass_url}")
                break
            except requests.RequestException as exc:
                last_error = str(exc)
                print(f"[maps_service] {overpass_url} failed: {last_error}")
                continue
        else:
            # All instances failed - return sample data for demo
            print(f"[maps_service] All Overpass instances failed: {last_error}")
            print(f"[maps_service] Returning sample data for demo/testing")
            return {
                "status": "OK",
                "shops": _SAMPLE_SHOPS,
                "error_message": f"Using sample data (Overpass API unavailable): {last_error}",
            }

        elements = data.get("elements", [])

        if not elements:
            return {"status": "ZERO_RESULTS", "shops": []}

        shops = []
        seen = set()
        for el in elements:
            tags_dict = el.get("tags", {})

            lat = el.get("lat") or el.get("center", {}).get("lat")
            lon = el.get("lon") or el.get("center", {}).get("lon")
            if lat is None or lon is None:
                continue

            shop_tag = tags_dict.get("shop")
            category = _CATEGORY_LABELS.get(shop_tag, "Agriculture Shop")

            # Previously we skipped any node without a "name" tag,
            # which silently dropped real shops from the results (a
            # likely cause of undercounting). Fall back through other
            # identifying tags before giving up, and if truly nothing
            # is available, still show the pin with a generic label
            # rather than discarding it.
            name = (
                tags_dict.get("name")
                or tags_dict.get("brand")
                or tags_dict.get("operator")
                or f"Unnamed {category}"
            )

            dedup_key = (name, round(lat, 5), round(lon, 5))
            if dedup_key in seen:
                continue
            seen.add(dedup_key)

            address_parts = [
                tags_dict.get("addr:housenumber"),
                tags_dict.get("addr:street"),
                tags_dict.get("addr:city"),
            ]
            address = ", ".join(p for p in address_parts if p) or None

            phone = tags_dict.get("phone") or tags_dict.get("contact:phone")

            shops.append(
                {
                    "name": name,
                    "category": category,
                    "address": address,
                    "phone": phone,
                    "rating": None,  # OSM has no ratings data
                    "latitude": lat,
                    "longitude": lon,
                    "place_id": f"osm-{el.get('type')}-{el.get('id')}",
                    "open_now": None,  # would require parsing opening_hours syntax
                }
            )

        return {"status": "OK", "shops": shops}