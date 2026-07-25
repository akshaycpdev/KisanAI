import google.generativeai as genai

# Replace with your Gemini API Key
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")

genai.configure(api_key=GEMINI_API_KEY)

model = genai.GenerativeModel("gemini-1.5-flash")


class ChatbotService:

    @staticmethod
    def ask(question: str):

        prompt = f"""
You are AgriAI, an AI assistant specialized in agriculture.

Answer only agriculture-related questions.

You help farmers with:

- Plant diseases
- Crop management
- Irrigation
- Fertilizers
- Weather advice
- Pest management
- Organic farming
- Soil health
- Harvesting
- Market advice

Rules:

1. Give simple farmer-friendly answers.
2. Use short paragraphs.
3. Use bullet points whenever possible.
4. Never answer unrelated topics.
5. If the question is unrelated to agriculture, politely say:
"I can only assist with agriculture-related questions."

Farmer Question:

{question}
"""

        response = model.generate_content(prompt)

        return response.text