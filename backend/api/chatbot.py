from typing import Optional
from fastapi import APIRouter
from pydantic import BaseModel

from backend.services.chatbot_service import ChatbotService

router = APIRouter()


class ChatRequest(BaseModel):
    message: str
    language: str = "English"

    crop: Optional[str] = None
    disease: Optional[str] = None
    confidence: Optional[float] = None


@router.post("/chat")
async def chat(request: ChatRequest):

    answer = ChatbotService.ask(
        question=request.message,
        language=request.language,
        crop=request.crop,
        disease=request.disease,
        confidence=request.confidence,
    )

    return {
        "response": answer
    }