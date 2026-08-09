"""
satellite_api.py — updated with per-farmer polygon ownership.

Fix 2: POST /satellite/polygons now stores user_id alongside the polygon
        name so every polygon is linked to the farmer who drew it.

Fix 3: GET /satellite/polygons?user_id=<id> returns ONLY that farmer's
        polygons instead of every polygon on the shared Agromonitoring key.
"""

import logging

from fastapi import APIRouter, HTTPException, Query

from models.satellite_request import CreatePolygonRequest, ImageSearchRequest
from services.satellite_service import SatelliteService

logger = logging.getLogger("agriai.satellite_api")

router = APIRouter(
    prefix="/satellite",
    tags=["Satellite"],
)


@router.get("/polygons")
def list_polygons(user_id: str = Query(..., description="Farmer's user ID")):
    """
    Fix 3 — returns ONLY polygons that belong to this farmer.
    Polygons are named with a user_id prefix (e.g. '42::MyFarm') so we
    can filter Agromonitoring's flat list without a separate database table.
    """
    try:
        all_polygons = SatelliteService.list_polygons()
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Agromonitoring error: {e}")

    # Filter: only return polygons whose name starts with this farmer's prefix
    prefix = f"{user_id}::"
    farmer_polygons = [
        {**p, "name": p["name"].replace(prefix, "", 1)}  # strip prefix before sending to app
        for p in all_polygons
        if isinstance(p.get("name"), str) and p["name"].startswith(prefix)
    ]

    return farmer_polygons


@router.post("/polygons")
def create_polygon(request: CreatePolygonRequest):
    """
    Fix 2 — stores user_id as a prefix in the polygon name.
    e.g. farmer with id=42 names field 'MyFarm' -> stored as '42::MyFarm'
    This lets us filter by farmer on GET without a separate DB table.
    """
    # Embed user_id into the name so we can filter later
    namespaced_name = f"{request.user_id}::{request.name}"

    geo_json = {
        "type": "Polygon",
        "coordinates": [request.coordinates],
    }
    try:
        result = SatelliteService.create_polygon(
            name=namespaced_name,
            geo_json=geo_json,
        )
        # Strip the prefix back out before returning to the app
        if isinstance(result.get("name"), str):
            result["name"] = result["name"].replace(f"{request.user_id}::", "", 1)
        return result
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
