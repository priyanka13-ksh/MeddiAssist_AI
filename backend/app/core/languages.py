"""
MedVision AI — Indian Languages Registry & Translation Helper
Supports 10 Indian Languages + English
"""

SUPPORTED_LANGUAGES = {
    "en": {"name": "English", "native": "English"},
    "hi": {"name": "Hindi", "native": "हिंदी"},
    "gu": {"name": "Gujarati", "native": "ગુજરાતી"},
    "bn": {"name": "Bengali", "native": "বাংলা"},
    "mr": {"name": "Marathi", "native": "मराठी"},
    "ta": {"name": "Tamil", "native": "தமிழ்"},
    "te": {"name": "Telugu", "native": "తెలుగు"},
    "kn": {"name": "Kannada", "native": "ಕನ್ನಡ"},
    "ml": {"name": "Malayalam", "native": "മലയാളം"},
    "pa": {"name": "Punjabi", "native": "ਪੰਜਾਬੀ"},
    "or": {"name": "Odia", "native": "ଓଡ଼ିଆ"},
}

def get_language_prompt_instruction(lang_code: str) -> str:
    """
    Returns a strict system prompt instruction enforcing the response language.
    """
    lang_info = SUPPORTED_LANGUAGES.get(lang_code.lower(), SUPPORTED_LANGUAGES["en"])
    lang_name = lang_info["name"]
    lang_native = lang_info["native"]

    if lang_code.lower() == "en":
        return ""

    return (
        f"\n\nCRITICAL LANGUAGE INSTRUCTION:\n"
        f"Regardless of the language used in the input prompt or user message, "
        f"you MUST write your entire output strictly in {lang_name} ({lang_native}). "
        f"Use natural, polite, clear, and medically accurate {lang_name} phrasing. "
        f"Keep medical terms easy to understand in {lang_name}."
    )
