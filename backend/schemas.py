from typing import List, Dict, Optional
from pydantic import BaseModel


class PredictionCandidate(BaseModel):
    crop: str
    disease: str
    confidence: float


class PredictionResponse(BaseModel):
    crop: str
    disease: str
    confidence: float

    description: str
    symptoms: List[str]
    treatment: List[str]
    prevention: List[str]

    inference_ms: float
    low_confidence: Optional[bool] = False
    warning: Optional[str] = None
    top_predictions: Optional[List[PredictionCandidate]] = None