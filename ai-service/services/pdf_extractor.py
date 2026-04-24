import os
import re

import fitz

MAX_TEXT_LENGTH = 50000


def _normalize_text(text: str) -> str:
    lines = [re.sub(r"\s+", " ", line).strip() for line in text.splitlines()]
    non_empty_lines = [line for line in lines if line]
    normalized = "\n".join(non_empty_lines).strip()
    return normalized[:MAX_TEXT_LENGTH]


def extract_text(file_path: str) -> str:
    if not os.path.exists(file_path):
        raise FileNotFoundError(f"File not found: {file_path}")

    page_texts: list[str] = []
    with fitz.open(file_path) as pdf_document:
        for page in pdf_document:
            text = page.get_text("text")
            if text and text.strip():
                page_texts.append(text)

    combined_text = "\n".join(page_texts)
    normalized_text = _normalize_text(combined_text)

    if not normalized_text:
        raise ValueError("Could not extract text from PDF file.")

    return normalized_text
