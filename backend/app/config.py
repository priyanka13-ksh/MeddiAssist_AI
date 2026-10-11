import os

from pydantic_settings import (
    BaseSettings,
    SettingsConfigDict,
)


BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class Settings(BaseSettings):
    """Central app configuration, loaded from environment variables / .env.
    Never hardcode paths or secrets elsewhere — import `settings` instead.
    """

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        protected_namespaces=("settings_",),
    )

    database_url: str = f"sqlite:///{os.path.join(BASE_DIR, 'medvision.db')}"

    firebase_service_account_path: str = os.path.join(
        BASE_DIR, "serviceAccountKey.json"
    )

    cors_origins: str = "*"

    upload_dir: str = os.path.join(BASE_DIR, "uploads")
    heatmap_dir: str = os.path.join(BASE_DIR, "heatmaps")
    report_dir: str = os.path.join(BASE_DIR, "reports")
    model_dir: str = os.path.join(BASE_DIR, "models")

    gemini_api_key: str = ""

    gemini_model: str = "gemini-2.5-flash"

    @property
    def cors_origin_list(self) -> list[str]:
        if self.cors_origins.strip() == "*":
            return ["*"]

        return [
            o.strip()
            for o in self.cors_origins.split(",")
            if o.strip()
        ]


settings = Settings()


# Make sure local storage directories exist
# at import time.
for _dir in [
    settings.upload_dir,
    settings.heatmap_dir,
    settings.report_dir,
    settings.model_dir,
]:
    os.makedirs(
        _dir,
        exist_ok=True,
    )