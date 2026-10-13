import logging
import sys
import os

# Add backend directory to Python path when running as backend.main
backend_dir = os.path.dirname(os.path.abspath(__file__))
if backend_dir not in sys.path:
    sys.path.insert(0, backend_dir)

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routes import router as predict_router
from api.auth import router as auth_router
from api.chatbot import router as chatbot_router
from api.severity_api import router as severity_router
from api.schemes import router as scheme_router
from api.market_api import router as market_router
from api.fertilizer import router as fertilizer_router
from api.maps_api import router as maps_router
from database.database import engine, Base, check_db_connection
from services.market_service import MarketService

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("agriai.main")


app = FastAPI(
    title="KISANAI API",
    version="1.0.0",
)


@app.on_event("startup")
def on_startup():
    """
    Verify PostgreSQL is reachable and create any missing tables.
    This makes DB problems visible in the server logs immediately,
    instead of failing silently on every save_* call.
    """
    if check_db_connection():
        Base.metadata.create_all(bind=engine)
        logger.info("[startup] PostgreSQL tables verified/created.")
    else:
        logger.error(
            "[startup] Backend is running WITHOUT a working PostgreSQL "
            "connection. All chat/prediction/market/scheme/fertilizer "
            "data will fail to save until this is fixed."
        )

    # Render's network path to api.data.gov.in has proven to consistently
    # ReadTimeout on a per-request basis (confirmed via logs + a direct
    # curl test showing the key/API are fine) - so instead of blocking
    # every user's market-price request on that unreliable call, refresh
    # the app's common crops in the background on a schedule and serve
    # user requests from that cache instantly. See services/market_service.py.
    MarketService.start_background_refresh()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register all routers
app.include_router(predict_router)
app.include_router(auth_router)
app.include_router(chatbot_router)
app.include_router(severity_router)
app.include_router(scheme_router)
app.include_router(market_router)
app.include_router(fertilizer_router)
app.include_router(maps_router)

@app.get("/")
def root():
    return {
        "message": "Welcome to KISANAI API"
    }
