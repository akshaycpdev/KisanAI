from fastapi import APIRouter, HTTPException

from models.satellite_request import CreatePolygonRequest, ImageSearchRequest
from services.satellite_service import SatelliteService

router = APIRouter(
    prefix="/satellite",
    tags=["Satellite"],
)


@router.get("/polygons")
def list_polygons():
    try:
        return SatelliteService.list_polygons()
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Agromonitoring error: {e}")


@router.post("/polygons")
def create_polygon(request: CreatePolygonRequest):
    geo_json = {
        "type": "Polygon",
        "coordinates": [request.coordinates],
    }
    try:
        return SatelliteService.create_polygon(name=request.name, geo_json=geo_json)
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Agromonitoring error: {e}")


@router.post("/imagery")
def get_imagery(request: ImageSearchRequest):
    result = SatelliteService.get_imagery(
        polygon_id=request.polygon_id,
        start=request.start,
        end=request.end,
    )

    if result["status"] != "OK":
        raise HTTPException(
            status_code=502,
            detail=f"Agromonitoring error ({result.get('status_code')}): {result.get('message')}",
        )

    return result