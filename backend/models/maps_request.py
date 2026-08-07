from typing import Optional
from pydantic import BaseModel


class GeocodeRequest(BaseModel):
    address: str


class NearbyShopsRequest(BaseModel):
    latitude: float
    longitude: float
    radius_m: Optional[int] = 50000
    keyword: Optional[str] = "fertilizer shop"