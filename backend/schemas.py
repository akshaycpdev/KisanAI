from typing import List
from pydantic import BaseModel


class PredictionResponse(BaseModel):
    crop: str
    disease: str
    confidence: float

    description: str
    symptoms: List[str]
    treatment: List[str]
    prevention: List[str]

    inference_ms: float