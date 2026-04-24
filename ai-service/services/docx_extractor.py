import os
import re

from docx import Document

MAX_TEXT_LENGTH = 50000


def _normalize_text(text: str) -> str:
    lines = [re.sub(r"\s+", " ", line).strip() for line in text.splitlines()]
    non_empty_lines = [line for line in lines if line]
    normalized = "\n".join(non_empty_lines).strip()
    return normalized[:MAX_TEXT_LENGTH]


def extract_text(file_path: str) -> str:
    if not os.path.exists(file_path):
        raise FileNotFoundError(f"File not found: {file_path}")

    document = Document(file_path)
    chunks: list[str] = []

    for paragraph in document.paragraphs:
        text = paragraph.text.strip()
        if text:
            chunks.append(text)

    for table in document.tables:
        for row in table.rows:
            for cell in row.cells:
                text = cell.text.strip()
                if text:
                    chunks.append(text)

    combined_text = "\n".join(chunks)
    normalized_text = _normalize_text(combined_text)

    if not normalized_text:
        raise ValueError("Could not extract text from DOCX file.")

    return normalized_text
