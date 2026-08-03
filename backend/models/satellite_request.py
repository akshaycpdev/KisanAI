from typing import List, Optional
from pydantic import BaseModel


class CreatePolygonRequest(BaseModel):
    name: str
    coordinates: List[List[float]]


class ImageSearchRequest(BaseModel):
    polygon_id: str
    start: int
    end: int