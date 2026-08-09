import json
import logging

from database.database import SessionLocal
from database.models import (
    ChatHistory,
    Field,
    PredictionHistory,
    SeverityHistory,
    SchemeQuery,
    MarketQuery,
    FertilizerQuery,
)

logger = logging.getLogger("agriai.crud")


def _save(record):
    """
    Shared save helper: commits `record` to PostgreSQL.

    Always closes the session (even on failure) so a failed write can't
    leak a connection out of the pool, and always rolls back a failed
    transaction before closing. Re-raises so callers' try/except blocks
    can log/handle it — but the session itself is never left dangling.
    """
    db = SessionLocal()
    try:
        db.add(record)
        db.commit()
        db.refresh(record)
        return record
    except Exception:
        db.rollback()
        logger.exception(
            "[database] Failed to save %s to PostgreSQL",
            type(record).__name__,
        )
        raise
    finally:
        db.close()


def save_chat(user_id: str, question: str, answer: str):
    return _save(ChatHistory(user_id=user_id, question=question, answer=answer))


def save_prediction(
    crop: str,
    disease: str,
    confidence: float,
    inference_ms: float = None,
    filename: str = None,
    user_id: str = None,
):
    return _save(
        PredictionHistory(
            user_id=user_id,
            filename=filename,
            crop=crop,
            disease=disease,
            confidence=confidence,
            inference_ms=inference_ms,
        )
    )


def save_severity(
    severity: str,
    confidence: float,
    recommendation: str = None,
    filename: str = None,
    user_id: str = None,
):
    return _save(
        SeverityHistory(
            user_id=user_id,
            filename=filename,
            severity=severity,
            confidence=confidence,
            recommendation=recommendation,
        )
    )


def save_field(
    user_id: str,
    name: str,
    coordinates: list,
    agro_polygon_id: str = None,
    area_hectares: float = None,
    center: list = None,
):
    """Persist a farmer's field boundary. `coordinates` is a closed ring
    of [lng, lat] pairs; `center` is an optional [lng, lat] pair."""
    return _save(
        Field(
            user_id=user_id,
            name=name,
            agro_polygon_id=agro_polygon_id,
            coordinates_json=json.dumps(coordinates),
            area_hectares=area_hectares,
            center_lng=(center[0] if center else None),
            center_lat=(center[1] if center else None),
        )
    )


def get_fields_by_user(user_id: str):
    db = SessionLocal()
    try:
        return (
            db.query(Field)
            .filter(Field.user_id == user_id)
            .order_by(Field.created_at.desc())
            .all()
        )
    finally:
        db.close()


def get_field(field_id: int):
    db = SessionLocal()
    try:
        return db.query(Field).filter(Field.id == field_id).first()
    finally:
        db.close()


def get_field_by_polygon_id(polygon_id: str, user_id: str):
    """Looks up a field this farmer owns by the id the frontend is using to
    reference it — which is either the Agromonitoring polygon id
    (`agro_polygon_id`) or, if that registration never succeeded, our own
    local row id (see `_field_to_response` in api/satellite_api.py).

    Used to verify ownership before fetching imagery for a polygon, so one
    farmer can't pull another farmer's field imagery by guessing/reusing a
    polygon id.
    """
    db = SessionLocal()
    try:
        query = db.query(Field).filter(Field.user_id == user_id)
        field = query.filter(Field.agro_polygon_id == polygon_id).first()
        if field is None and polygon_id.isdigit():
            field = query.filter(Field.id == int(polygon_id)).first()
        return field
    finally:
        db.close()


def delete_field(field_id: int, user_id: str) -> bool:
    """Deletes a field only if it belongs to `user_id`. Returns True if a
    row was deleted."""
    db = SessionLocal()
    try:
        record = (
            db.query(Field)
            .filter(Field.id == field_id, Field.user_id == user_id)
            .first()
        )
        if record is None:
            return False
        db.delete(record)
        db.commit()
        return True
    except Exception:
        db.rollback()
        logger.exception("[database] Failed to delete field %s", field_id)
        raise
    finally:
        db.close()


def save_scheme_query(
    query_type: str,
    search_term: str = None,
    crop: str = None,
    state: str = None,
    result_count: int = None,
):
    return _save(
        SchemeQuery(
            query_type=query_type,
            search_term=search_term,
            crop=crop,
            state=state,
            result_count=result_count,
        )
    )


def save_market_query(
    commodity: str,
    state: str = None,
    district: str = None,
    market: str = None,
    result_json: str = None,
):
    return _save(
        MarketQuery(
            commodity=commodity,
            state=state,
            district=district,
            market=market,
            result_json=result_json,
        )
    )


def save_fertilizer_query(
    crop: str,
    disease: str,
    soil: str,
    result_json: str = None,
):
    return _save(
        FertilizerQuery(
            crop=crop,
            disease=disease,
            soil=soil,
            result_json=result_json,
        )
    )