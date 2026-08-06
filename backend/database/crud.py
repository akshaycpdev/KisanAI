import logging

from database.database import SessionLocal
from database.models import (
    ChatHistory,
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
