from typing import Optional
from pydantic import BaseModel

class MarketRequest(BaseModel):
    commodity: str
    state: Optional[str] = None
    district: Optional[str] = None
    market: Optional[str] = None