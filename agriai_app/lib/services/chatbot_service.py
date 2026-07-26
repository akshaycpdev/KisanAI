import os
from dotenv import load_dotenv
from google import genai

load_dotenv()

client = genai.Client(
    api_key=os.getenv("GEMINI_API_KEY")
)

MODEL = "gemini-2.5-flash-lite"


class ChatbotService:

    @staticmethod
    def ask(question: str, language: str = "English"):

        prompt = f"""
You are AgriAI, an AI assistant specialized in agriculture.

Answer ONLY agriculture-related questions.

You help farmers with:
• Plant diseases
• Crop management
• Irrigation
• Fertilizers
• Soil testing
• Soil health
• Crop recommendation
• Weather advice
• Pest management
• Organic farming
• Harvesting
• Market price guidance
• Government agricultural schemes

Rules:
1. Reply in {language}.
2. Use simple farmer-friendly language.
3. Keep answers short and practical.
4. Use bullet points whenever useful.
5. If the question is NOT related to agriculture, reply:
   "I can only assist with agriculture-related questions."

Farmer Question:
{question}
"""

        response = client.models.generate_content(
            model=MODEL,
            contents=prompt,
        )

        return response.text