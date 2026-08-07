import time

import requests

from config import settings

# --- Free OpenStreetMap-based services (no API key required) ---
NOMINATIM_URL = "https://nominatim.openstreetmap.org/search"
OVERPASS_URL = "https://overpass-api.de/api/interpreter"

# Nominatim's usage policy requires a descriptive User-Agent and caps
# usage at ~1 request/second for the public instance.
# https://operations.osmfoundation.org/policies/nominatim/
_contact = settings.CONTACT_EMAIL or "no-contact-set"
HEADERS = {"User-Agent": f"{settings.APP_NAME}/{settings.APP_VERSION} (contact: {_contact})"}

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


def _tags_for_keyword(keyword: str):
    keyword_lower = (keyword or "").lower()
    for key, tags in _KEYWORD_TAG_MAP.items():
        if key in keyword_lower:
            return tags
    return _DEFAULT_TAGS


class MapsService:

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
        """Find nearby agri/fertilizer/garden shops using the Overpass API
        (queries live OpenStreetMap data — free, no API key required)."""
        tags = _tags_for_keyword(keyword)
        tag_filters = "".join(
            f'node["{k}"="{v}"](around:{radius_m},{latitude},{longitude});'
            f'way["{k}"="{v}"](around:{radius_m},{latitude},{longitude});'
            for k, v in tags
        )
        query = f"""
        [out:json][timeout:40];
        (
          {tag_filters}
        );
        out center tags;
        """

        try:
            response = requests.post(
                OVERPASS_URL, data={"data": query}, timeout=45
            )
            response.raise_for_status()
            data = response.json()
        except requests.RequestException as exc:
            return {
                "status": "ERROR",
                "error_message": str(exc),
                "shops": [],
            }

        elements = data.get("elements", [])

        if not elements:
            return {"status": "ZERO_RESULTS", "shops": []}

        shops = []
        seen = set()
        for el in elements:
            tags_dict = el.get("tags", {})
            name = tags_dict.get("name")
            if not name:
                continue  # skip unnamed nodes, not useful to show a user

            lat = el.get("lat") or el.get("center", {}).get("lat")
            lon = el.get("lon") or el.get("center", {}).get("lon")
            if lat is None or lon is None:
                continue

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

            shops.append(
                {
                    "name": name,
                    "address": address,
                    "rating": None,  # OSM has no ratings data
                    "latitude": lat,
                    "longitude": lon,
                    "place_id": f"osm-{el.get('type')}-{el.get('id')}",
                    "open_now": None,  # would require parsing opening_hours syntax
                }
            )

        return {"status": "OK", "shops": shops}