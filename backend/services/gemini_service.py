import os
from dotenv import load_dotenv
from openai import OpenAI

load_dotenv()

client = OpenAI(
    api_key=os.getenv("GROQ_API_KEY"),
    base_url="https://api.groq.com/openai/v1",
)

MODEL = "llama-3.3-70b-versatile"


class GeminiService:

    @staticmethod
    def ask(
        question,
        language,
        crop=None,
        disease=None,
        confidence=None,
    ):

        prediction = ""

        if crop and disease:
            prediction = f"""
Detected Crop: {crop}
Detected Disease: {disease}
Prediction Confidence: {confidence}%
"""

        prompt = f"""
You are KISANAI, an expert agriculture assistant.

Answer ONLY agriculture-related questions.

Reply in {language}.

{prediction}

Rules:
- Give practical advice.
- Keep answers short.
- Use bullet points whenever possible.
- If the question is unrelated to agriculture, reply:
"I can only assist with agriculture-related questions."

Farmer Question:
{question}
"""

        try:
            response = client.chat.completions.create(
                model=MODEL,
                messages=[
                    {
                        "role": "system",
                        "content": "You are an expert agriculture assistant."
                    },
                    {
                        "role": "user",
                        "content": prompt
                    }
                ],
                temperature=0.3,
            )

            return response.choices[0].message.content

        except Exception as e:
            print("Groq Error:", e)
            return "Sorry, AI service is temporarily unavailable."