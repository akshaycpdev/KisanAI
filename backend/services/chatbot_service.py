from backend.services.gemini_service import GeminiService

class ChatbotService:
    @staticmethod
    def ask(message: str) -> str:
        # Calls the static ask method on GeminiService
        return GeminiService.ask(message)