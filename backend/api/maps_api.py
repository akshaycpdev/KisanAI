from fastapi import APIRouter, HTTPException

from models.maps_request import GeocodeRequest, NearbyShopsRequest
from services.maps_service import MapsService

router = APIRouter(
    prefix="/maps",
    tags=["Maps"],
)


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
    result = MapsService.nearby_shops(
        latitude=request.latitude,
        longitude=request.longitude,
        radius_m=request.radius_m,
        keyword=request.keyword,
    )

    if result["status"] not in ("OK", "ZERO_RESULTS"):
        raise HTTPException(
            status_code=502,
            detail=f"OpenStreetMap Overpass API error (status: {result['status']}, message: {result.get('error_message')})",
        )

    return result