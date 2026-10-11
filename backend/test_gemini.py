from google import genai
from app.config import settings

client = genai.Client(api_key=settings.gemini_api_key)

print("\nModels available for generateContent:\n")

for model in client.models.list():
    if model.supported_actions and "generateContent" in model.supported_actions:
        print(model.name)