import io
import logging
import os
import re
from concurrent.futures import ThreadPoolExecutor

import fitz
import pytesseract
from PIL import Image

from core.config import settings

logger = logging.getLogger(__name__)

MAX_TEXT_LENGTH = 50000
MIN_TEXT_CHARS_PER_PAGE = 10

if settings.tesseract_cmd:
    pytesseract.pytesseract.tesseract_cmd = settings.tesseract_cmd


def _normalize_text(text: str) -> str:
    lines = [re.sub(r"\s+", " ", line).strip() for line in text.splitlines()]
    non_empty_lines = [line for line in lines if line]
    normalized = "\n".join(non_empty_lines).strip()
    return normalized[:MAX_TEXT_LENGTH]


def _page_has_text(text: str) -> bool:
    if not text:
        return False
    stripped = re.sub(r"\s+", "", text)
    return len(stripped) >= MIN_TEXT_CHARS_PER_PAGE


def _ocr_page_bytes(page_bytes: bytes, dpi: int, lang: str) -> str:
    try:
        with fitz.open(stream=page_bytes, filetype="pdf") as single_page_doc:
            page = single_page_doc[0]
            pix = page.get_pixmap(dpi=dpi, alpha=False)
            img = Image.open(io.BytesIO(pix.tobytes("png")))
            return pytesseract.image_to_string(img, lang=lang)
    except Exception as exc:
        logger.warning("OCR failed for a page: %s", exc)
        return ""


def _run_ocr_parallel(
    pdf_document: "fitz.Document",
    page_indices: list[int],
    dpi: int,
    lang: str,
    max_workers: int,
) -> dict[int, str]:
    page_bytes_map: dict[int, bytes] = {}
    for idx in page_indices:
        single_doc = fitz.open()
        single_doc.insert_pdf(pdf_document, from_page=idx, to_page=idx)
        page_bytes_map[idx] = single_doc.tobytes()
        single_doc.close()

    results: dict[int, str] = {}
    with ThreadPoolExecutor(max_workers=max_workers) as executor:
        future_to_idx = {
            executor.submit(_ocr_page_bytes, page_bytes_map[idx], dpi, lang): idx
            for idx in page_indices
        }
        for future in future_to_idx:
            idx = future_to_idx[future]
            try:
                results[idx] = future.result()
            except Exception as exc:
                logger.warning("OCR task failed for page %d: %s", idx, exc)
                results[idx] = ""
    return results


def extract_text(file_path: str) -> str:
    if not os.path.exists(file_path):
        raise FileNotFoundError(f"File not found: {file_path}")

    page_texts: dict[int, str] = {}
    empty_page_indices: list[int] = []

    with fitz.open(file_path) as pdf_document:
        total_pages = len(pdf_document)

        for idx, page in enumerate(pdf_document):
            text = page.get_text("text")
            if _page_has_text(text):
                page_texts[idx] = text
            else:
                empty_page_indices.append(idx)

        if empty_page_indices and settings.ocr_enabled:
            if total_pages > settings.ocr_max_pages:
                logger.warning(
                    "PDF has %d pages, exceeds OCR_MAX_PAGES=%d. Skipping OCR fallback.",
                    total_pages,
                    settings.ocr_max_pages,
                )
            else:
                logger.info(
                    "Running OCR fallback on %d/%d pages (dpi=%d, lang=%s, workers=%d).",
                    len(empty_page_indices),
                    total_pages,
                    settings.ocr_dpi,
                    settings.ocr_lang,
                    settings.ocr_max_workers,
                )
                ocr_results = _run_ocr_parallel(
                    pdf_document,
                    empty_page_indices,
                    settings.ocr_dpi,
                    settings.ocr_lang,
                    settings.ocr_max_workers,
                )
                for idx, ocr_text in ocr_results.items():
                    if ocr_text and ocr_text.strip():
                        page_texts[idx] = ocr_text

    ordered_texts = [page_texts[i] for i in sorted(page_texts.keys())]
    combined_text = "\n".join(ordered_texts)
    normalized_text = _normalize_text(combined_text)

    if not normalized_text:
        raise ValueError("Could not extract text from PDF file.")

    return normalized_text
