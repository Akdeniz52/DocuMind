import os
from dataclasses import dataclass

from dotenv import load_dotenv

load_dotenv()


@dataclass
class Settings:
    gemini_api_key: str = os.getenv("GEMINI_API_KEY", "")
    host: str = os.getenv("HOST", "0.0.0.0")
    port: int = int(os.getenv("PORT", "8000"))
    ocr_enabled: bool = os.getenv("OCR_ENABLED", "true").lower() == "true"
    ocr_dpi: int = int(os.getenv("OCR_DPI", "200"))
    ocr_lang: str = os.getenv("OCR_LANG", "tur+eng")
    ocr_max_pages: int = int(os.getenv("OCR_MAX_PAGES", "100"))
    ocr_max_workers: int = int(os.getenv("OCR_MAX_WORKERS", "4"))
    tesseract_cmd: str = os.getenv("TESSERACT_CMD", "")


settings = Settings()
