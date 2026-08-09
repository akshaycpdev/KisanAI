from typing import List, Optional
from pydantic import BaseModel


class CreatePolygonRequest(BaseModel):
    name: str
    coordinates: List[List[float]]
    user_id: str  # Fix 2: link polygon to farmer's account


class ImageSearchRequest(BaseModel):
    polygon_id: str
    start: int
    end: int
    user_id: str  # Fix 3: filter imagery by farmer
