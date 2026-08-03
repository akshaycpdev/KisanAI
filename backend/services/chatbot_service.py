from services.gemini_service import GeminiService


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

        # Note: the conversation is saved by the caller (api/chatbot.py),
        # which already wraps save_chat in its own try/except.
        return response