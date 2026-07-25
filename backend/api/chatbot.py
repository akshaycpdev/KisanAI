from fastapi import APIRouter
from pydantic import BaseModel
from backend.services.chatbot_service import ChatbotService

router = APIRouter()

class ChatRequest(BaseModel):
    message: str

@router.post("/chat")
async def chat(request: ChatRequest):
    answer = ChatbotService.ask(request.message)
    return {"response": answer}