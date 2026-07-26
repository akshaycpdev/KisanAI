from backend.services.gemini_service import GeminiService


class ChatbotService:

    @staticmethod
    def ask(
        question,
        language="English",
        crop=None,
        disease=None,
        confidence=None,
    ):

        return GeminiService.ask(
            question=question,
            language=language,
            crop=crop,
            disease=disease,
            confidence=confidence,
        )