from database.database import SessionLocal
from database.models import (
    ChatHistory,
    PredictionHistory,
    SeverityHistory,
    SchemeQuery,
    MarketQuery,
    FertilizerQuery,
)


def save_chat(user_id: str, question: str, answer: str):
    db = SessionLocal()
    chat = ChatHistory(user_id=user_id, question=question, answer=answer)
    db.add(chat)
    db.commit()
    db.close()


def save_prediction(
    crop: str,
    disease: str,
    confidence: float,
    inference_ms: float = None,
    filename: str = None,
    user_id: str = None,
):
    db = SessionLocal()
    record = PredictionHistory(
        user_id=user_id,
        filename=filename,
        crop=crop,
        disease=disease,
        confidence=confidence,
        inference_ms=inference_ms,
    )
    db.add(record)
    db.commit()
    db.close()


def save_severity(
    severity: str,
    confidence: float,
    recommendation: str = None,
    filename: str = None,
    user_id: str = None,
):
    db = SessionLocal()
    record = SeverityHistory(
        user_id=user_id,
        filename=filename,
        severity=severity,
        confidence=confidence,
        recommendation=recommendation,
    )
    db.add(record)
    db.commit()
    db.close()


def save_scheme_query(
    query_type: str,
    search_term: str = None,
    crop: str = None,
    state: str = None,
    result_count: int = None,
):
    db = SessionLocal()
    record = SchemeQuery(
        query_type=query_type,
        search_term=search_term,
        crop=crop,
        state=state,
        result_count=result_count,
    )
    db.add(record)
    db.commit()
    db.close()


def save_market_query(
    commodity: str,
    state: str = None,
    district: str = None,
    market: str = None,
    result_json: str = None,
):
    db = SessionLocal()
    record = MarketQuery(
        commodity=commodity,
        state=state,
        district=district,
        market=market,
        result_json=result_json,
    )
    db.add(record)
    db.commit()
    db.close()


def save_fertilizer_query(
    crop: str,
    disease: str,
    soil: str,
    result_json: str = None,
):
    db = SessionLocal()
    record = FertilizerQuery(
        crop=crop,
        disease=disease,
        soil=soil,
        result_json=result_json,
    )
    db.add(record)
    db.commit()
    db.close()
