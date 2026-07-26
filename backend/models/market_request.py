from pydantic import BaseModel


class MarketRequest(BaseModel):
    crop: str
    state: str | None = None