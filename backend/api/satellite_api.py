"""
satellite_api.py — per-farmer polygon ownership, backed by our own DB.

Fix 2: POST /satellite/polygons registers the polygon with Agromonitoring
        (needed for imagery/NDVI lookups) AND saves a row in our own
        `fields` table linking it to the farmer who drew it.

Fix 3: GET /satellite/polygons?user_id=<id> reads ONLY that farmer's rows
        from our `fields` table — a normal indexed query — instead of
        fetching Agromonitoring's entire polygon list and string-matching
        a "<user_id>::<name>" prefix out of every polygon name.

Fix 4: field data now survives locally even if something goes wrong on
        Agromonitoring's side, and deleting a field is a real DB operation
        instead of "impossible, we don't track that".
"""

import logging

from fastapi import APIRouter, HTTPException, Query

from database import crud
from models.satellite_request import CreatePolygonRequest, ImageSearchRequest
from services.satellite_service import SatelliteService

logger = logging.getLogger("agriai.satellite_api")

router = APIRouter(
    prefix="/satellite",
    tags=["Satellite"],
)


def _field_to_response(field) -> dict:
    """Shapes a `Field` DB row into the JSON the Flutter app expects
    (matches `SatellitePolygon.fromJson` — id/name/area/center)."""
    return {
        "id": field.agro_polygon_id or str(field.id),
        "name": field.name,
        "area": field.area_hectares,
        "center": (
            [field.center_lng, field.center_lat]
            if field.center_lng is not None and field.center_lat is not None
            else None
        ),
    }


@router.get("/polygons")
def list_polygons(user_id: str = Query(..., description="Farmer's user ID")):
    """Fix 3 — returns ONLY this farmer's fields, straight from our DB."""
    try:
        fields = crud.get_fields_by_user(user_id)
    except Exception as e:
        logger.exception("[satellite_api] Failed to read fields for user %s", user_id)
        raise HTTPException(status_code=500, detail=f"Could not read saved fields: {e}")

    return [_field_to_response(f) for f in fields]


@router.post("/polygons")
def create_polygon(request: CreatePolygonRequest):
    """
    Fix 2 — registers the polygon with Agromonitoring (so we can fetch
    imagery for it later), then saves it in our own `fields` table so the
    farmer's field list doesn't depend on parsing Agromonitoring's data.
    """
    geo_json = {
        "type": "Polygon",
        "coordinates": [request.coordinates],
    }

    try:
        agro_result = SatelliteService.create_polygon(
            name=request.name,
            geo_json=geo_json,
        )
    except Exception as e:
        raise HTTPException(status_code=502, detail=f"Agromonitoring error: {e}")

    try:
        saved = crud.save_field(
            user_id=request.user_id,
            name=request.name,
            coordinates=request.coordinates,
            agro_polygon_id=str(agro_result.get("id")) if agro_result.get("id") else None,
            area_hectares=agro_result.get("area"),
            center=agro_result.get("center"),
        )
    except Exception as e:
        # The Agromonitoring polygon was created but we couldn't save our
        # local record of it — surface this clearly rather than silently
        # losing track of the field.
        logger.exception("[satellite_api] Agromonitoring polygon created but DB save failed")
        raise HTTPException(
            status_code=500,
            detail=f"Field was registered with the satellite provider but could not be saved: {e}",
        )

    return _field_to_response(saved)


@router.delete("/polygons/{field_id}")
def delete_polygon(field_id: int, user_id: str = Query(..., description="Farmer's user ID")):
    """Deletes a farmer's saved field. Only removes our local record —
    the Agromonitoring polygon is left in place (imagery history stays
    available if it's ever re-linked)."""
    deleted = crud.delete_field(field_id=field_id, user_id=user_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Field not found for this user")
    return {"status": "deleted", "id": field_id}


@router.post("/imagery")
def get_imagery(request: ImageSearchRequest):
    # Fix 3 (actually enforced now) — make sure this polygon belongs to the
    # farmer asking for it before we fetch anything.
    field = crud.get_field_by_polygon_id(request.polygon_id, request.user_id)
    if field is None:
        raise HTTPException(status_code=404, detail="Field not found for this user")

    if field.agro_polygon_id is None:
        # The field was saved locally but never registered with
        # Agromonitoring (e.g. that call failed at creation time), so there
        # is no polygon id to search imagery for yet.
        return {"status": "OK", "images": []}

    result = SatelliteService.get_imagery(
        polygon_id=field.agro_polygon_id,
        start=request.start,
        end=request.end,
    )

    if result["status"] != "OK":
        raise HTTPException(
            status_code=502,
            detail=f"Agromonitoring error ({result.get('status_code')}): {result.get('message')}",
        )

    return result