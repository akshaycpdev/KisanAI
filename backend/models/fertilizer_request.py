from pydantic import BaseModel

class FertilizerRequest(BaseModel):
    crop: str
    disease: str
    soil: str