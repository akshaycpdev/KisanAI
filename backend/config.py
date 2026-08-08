"""
Central configuration for the KISANAI backend.

All environment-driven settings live here so the rest of the codebase
doesn't need to call os.environ / load_dotenv directly.
"""

import os
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent

load_dotenv(BASE_DIR / ".env")


class Settings:
    # --- App ---
    APP_NAME: str = "KISANAI API"
    APP_VERSION: str = "1.0.0"

    # --- LLM / chatbot ---
    GROQ_API_KEY: str = os.getenv("GROQ_API_KEY", "")

    # --- Maps ---
    GOOGLE_MAPS_API_KEY: str = os.getenv("GOOGLE_MAPS_API_KEY", "")

    # Nominatim's usage policy requires a real contact (email or URL) in
    # the User-Agent header of every request. Set this in .env / Render env vars.
    CONTACT_EMAIL: str = os.getenv("CONTACT_EMAIL", "")
    
    
    # --- Satellite / Agromonitoring ---
    AGRO_API_KEY: str = os.getenv("AGRO_API_KEY", "")

    # --- Market prices (Agmarknet / data.gov.in) ---
    AGMARKNET_API_KEY: str = os.getenv("AGMARKNET_API_KEY", "")

    # Shared secret for the GitHub Actions relay that pushes live market
    # data to /market/ingest, since Render's own network can't reach
    # api.data.gov.in directly (confirmed via /market/debug-fetch: it
    # times out from Render's IP even with a working key/API).
    INGEST_SECRET: str = os.getenv("INGEST_SECRET", "")

    # --- Database ---
    DATABASE_URL: str = os.getenv(
        "DATABASE_URL", "postgresql://agriai:agriai@localhost:5432/agriai"
    )

    # --- Model ---
    MODEL_PATH: Path = BASE_DIR / "models" / "plant_disease_model.pt"
    CLASS_MAP_PATH: Path = BASE_DIR / "models" / "class_to_idx.json"
    IMAGE_SIZE: int = int(os.getenv("IMAGE_SIZE", 224))

    # --- Uploads ---
    MAX_UPLOAD_SIZE_MB: int = int(os.getenv("MAX_UPLOAD_SIZE_MB", 10))
    ALLOWED_IMAGE_TYPES: tuple = ("image/jpeg", "image/png", "image/webp")

    # --- CORS ---
    CORS_ORIGINS: list = os.getenv("CORS_ORIGINS", "*").split(",")


settings = Settings()

if not settings.GROQ_API_KEY:
    print("[config] Warning: GROQ_API_KEY is not set. Chatbot endpoints will fail.")

if not settings.GOOGLE_MAPS_API_KEY:
    print("[config] Warning: GOOGLE_MAPS_API_KEY is not set. Maps functionality will fail.")

if not settings.AGRO_API_KEY:
    print("[config] Warning: AGRO_API_KEY is not set. Satellite functionality will fail.")

if not settings.AGMARKNET_API_KEY:
    print("[config] Warning: AGMARKNET_API_KEY is not set. Market prices will fall back to cached data only.")

if not settings.INGEST_SECRET:
    print("[config] Warning: INGEST_SECRET is not set. /market/ingest is disabled, so the "
          "GitHub Actions market-price relay has nothing to authenticate against.")