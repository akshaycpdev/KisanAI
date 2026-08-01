from backend.services.gemini_service import GeminiService
from database.crud import save_chat


class ChatbotService:

    @staticmethod
    def ask(
        question,
        language="English",
        crop=None,
        disease=None,
        confidence=None,
        user_id="guest",   # Later we'll replace this with the logged-in user
    ):

        response = GeminiService.ask(
            question=question,
            language=language,
            crop=crop,
            disease=disease,
            confidence=confidence,
        )

        # Save the conversation
        save_chat(
            user_id=user_id,
            question=question,
            answer=response,
        )

        return response