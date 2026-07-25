import os
from google import genai
from dotenv import load_dotenv

load_dotenv()

# Get key from environment
api_key = os.getenv("GEMINI_API_KEY")

# Initialize client if API key exists
client = genai.Client(api_key=api_key) if api_key else None


# C:\AgriAI\agriai\backend\services\gemini_service.py

class GeminiService:
    @staticmethod
    def ask(message: str) -> str:
        # Update the model string to 'gemini-2.5-flash'
        response = client.models.generate_content(
            model='gemini-flash-latest',
            contents=message,
        )
        return response.text