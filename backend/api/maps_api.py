from fastapi import APIRouter, HTTPException

from models.maps_request import GeocodeRequest, NearbyShopsRequest
from services.maps_service import MapsService

router = APIRouter(
    prefix="/maps",
    tags=["Maps"],
)

# Hardcoded location used for the pre-demo cache warm-up endpoint below.
# Update these if your demo location changes.
_DEMO_LATITUDE = 13.0688   # Moodabidri, Karnataka
_DEMO_LONGITUDE = 74.9936


@router.post("/geocode")
def geocode_address(request: GeocodeRequest):
    result = MapsService.geocode(address=request.address)

    if result["status"] != "OK":
        raise HTTPException(
            status_code=404,
            detail=f"Could not geocode address (status: {result['status']}, message: {result.get('error_message')})",
        )

    return result


@router.post("/nearby-shops")
def get_nearby_shops(request: NearbyShopsRequest):
    print(f"[MAPS] Received request: lat={request.latitude}, lon={request.longitude}, radius={request.radius_m}, keyword={request.keyword}")
    result = MapsService.nearby_shops(
        latitude=request.latitude,
        longitude=request.longitude,
        radius_m=request.radius_m,
        keyword=request.keyword,
    )
    print(f"[MAPS] Returning {len(result.get('shops', []))} shops with status={result['status']}")

    if result["status"] not in ("OK", "ZERO_RESULTS"):
        raise HTTPException(
            status_code=502,
            detail=f"OpenStreetMap Overpass API error (status: {result['status']}, message: {result.get('error_message')})",
        )

    return result


@router.get("/warm-demo-cache")
def warm_demo_cache():
    """Keeps the nearby-shops cache warm for the fixed demo location
    (Moodabidri, Karnataka). Plain GET with no request body, so it's
    easy to ping from a free cron service like cron-job.org — hit this
    every few hours (less than the 6h cache TTL in maps_service.py) and
    the demo location's shop data will always be served instantly from
    cache, never depending on a live Overpass call during the demo
    itself.
    """
    result = MapsService.nearby_shops(
        latitude=_DEMO_LATITUDE,
        longitude=_DEMO_LONGITUDE,
        radius_m=50000,
        keyword="fertilizer shop",
    )
    return {
        "warmed": result["status"] in ("OK", "ZERO_RESULTS"),
        "status": result["status"],
        "shop_count": len(result.get("shops", [])),
    }


@router.post("/clear-cache")
def clear_cache():
    """Wipes the in-memory nearby-shops cache. Hit this after deploying
    a change to the Overpass query logic to force fresh results on the
    next /nearby-shops call, without needing a full server restart.

    Example: curl -X POST https://<your-backend>/maps/clear-cache
    """
    return MapsService.clear_cache()


@router.get("/cache-info")
def cache_info():
    """Diagnostic: lists what's currently cached (age, shop count per
    area) so you can confirm whether results are fresh or stale, and
    which query version produced them, straight from a browser.

    Example: open https://<your-backend>/maps/cache-info
    """
    return MapsService.cache_info()