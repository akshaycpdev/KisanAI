from typing import Optional
from fastapi import APIRouter
from pydantic import BaseModel

from backend.services.chatbot_service import ChatbotService
from database.crud import save_chat

router = APIRouter()


class ChatRequest(BaseModel):
    message: str
    language: str = "English"

    user_id: str = "anonymous"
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

    try:
        save_chat(
            user_id=request.user_id,
            question=request.message,
            answer=answer,
        )
    except Exception as db_error:
        # Don't fail the chat response if the DB write fails
        print(f"[chat_history] failed to save chat: {db_error}")

    return {
        "response": answer
    }