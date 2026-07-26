from pydantic import BaseModel


class SchemeRequest(BaseModel):
    crop: str
    state: str