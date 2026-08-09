from sqlalchemy import Column, Integer, String, Float, Text, DateTime
from datetime import datetime

from database.database import Base


class ChatHistory(Base):
    __tablename__ = "chat_history"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(String, nullable=False)
    question = Column(String, nullable=False)
    answer = Column(String, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)


class PredictionHistory(Base):
    __tablename__ = "prediction_history"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(String, nullable=True)
    filename = Column(String, nullable=True)
    crop = Column(String, nullable=False)
    disease = Column(String, nullable=False)
    confidence = Column(Float, nullable=False)
    inference_ms = Column(Float, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class SeverityHistory(Base):
    __tablename__ = "severity_history"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(String, nullable=True)
    filename = Column(String, nullable=True)
    severity = Column(String, nullable=False)
    confidence = Column(Float, nullable=False)
    recommendation = Column(String, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class SchemeQuery(Base):
    __tablename__ = "scheme_queries"

    id = Column(Integer, primary_key=True, index=True)
    query_type = Column(String, nullable=False)  # "list_all" | "search" | "recommend"
    search_term = Column(String, nullable=True)
    crop = Column(String, nullable=True)
    state = Column(String, nullable=True)
    result_count = Column(Integer, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class MarketQuery(Base):
    __tablename__ = "market_queries"

    id = Column(Integer, primary_key=True, index=True)
    commodity = Column(String, nullable=False)
    state = Column(String, nullable=True)
    district = Column(String, nullable=True)
    market = Column(String, nullable=True)
    result_json = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class Field(Base):
    """
    A farmer's field boundary.

    We store this locally (in addition to registering it with
    Agromonitoring — see services/satellite_service.py) so that:
      - listing a farmer's fields is a plain indexed DB query instead of
        fetching Agromonitoring's *entire* polygon list and string-matching
        a "<user_id>::<name>" prefix out of every polygon name, and
      - the field survives even if something goes wrong on Agromonitoring's
        side (renamed/duplicated/rate-limited), since the name and
        coordinates the farmer entered are safely ours.
    `agro_polygon_id` links back to the corresponding Agromonitoring
    polygon (used to fetch imagery/NDVI for this field).
    """

    __tablename__ = "fields"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(String, nullable=False, index=True)
    name = Column(String, nullable=False)
    agro_polygon_id = Column(String, nullable=True, index=True)
    # GeoJSON polygon coordinates ([[lng, lat], [lng, lat], ...] closed ring),
    # stored as JSON text — no PostGIS extension required.
    coordinates_json = Column(Text, nullable=False)
    area_hectares = Column(Float, nullable=True)
    center_lng = Column(Float, nullable=True)
    center_lat = Column(Float, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class FertilizerQuery(Base):
    __tablename__ = "fertilizer_queries"

    id = Column(Integer, primary_key=True, index=True)
    crop = Column(String, nullable=False)
    disease = Column(String, nullable=False)
    soil = Column(String, nullable=False)
    result_json = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)