from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routes import router as predict_router
from api.chatbot import router as chatbot_router
from api.severity_api import router as severity_router
from api.schemes import router as scheme_router
from api.market_api import router as market_router
from api.fertilizer import router as fertilizer_router
from api.maps_api import router as maps_router
from api.satellite_api import router as satellite_router


app = FastAPI(
    title="KISANAI API",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Register all routers
app.include_router(predict_router)
app.include_router(chatbot_router)
app.include_router(severity_router)
app.include_router(scheme_router)
app.include_router(market_router)
app.include_router(fertilizer_router)
app.include_router(maps_router)
app.include_router(satellite_router)

@app.get("/")
def root():
    return {
        "message": "Welcome to KISANAI API"
    }