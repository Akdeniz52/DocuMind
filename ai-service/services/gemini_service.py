import json
import logging
import time
from typing import Any

from google import genai
from google.api_core.exceptions import ResourceExhausted, TooManyRequests
from google.genai.errors import ClientError, ServerError

from core.config import settings

logger = logging.getLogger(__name__)
MODELS = [
    "models/gemini-2.5-flash",
    "models/gemma-3-27b-it",
    "models/gemma-3-12b-it",
    "models/gemma-3-4b-it",
    "models/gemini-3.1-flash-lite-preview",
    "models/gemini-3-flash-preview",
    "models/gemini-2.5-flash-lite",
]


def _build_prompt(text: str) -> str:
    return f"""
Analyze the following document and provide a response in valid JSON format only.
No explanation, no markdown, no code blocks. Just raw JSON.

Return exactly this structure:
{{
  "keywords": ["keyword1", "keyword2", "keyword3", "keyword4", "keyword5", "keyword6", "keyword7", "keyword8", "keyword9", "keyword10"],
  "summary": "A clear summary of the document in 8-10 sentences."
}}

Rules:
- keywords: exactly 10 keywords, most relevant to the document content
- summary: exactly 8 to 10 sentences, covering the main topic, key points, and important details
- Both keywords and summary must be in the same language as the document

Document:
{text}
""".strip()


def _extract_json(text: str) -> dict[str, Any]:
    stripped = text.strip()

    # Handle occasional markdown code fences from model output.
    if stripped.startswith("```"):
        stripped = stripped.strip("`")
        if stripped.lower().startswith("json"):
            stripped = stripped[4:].strip()

    start_idx = stripped.find("{")
    end_idx = stripped.rfind("}")
    if start_idx == -1 or end_idx == -1 or end_idx <= start_idx:
        raise ValueError("No valid JSON object found in Gemini response.")

    return json.loads(stripped[start_idx : end_idx + 1])


def analyze_document(text: str, document_id: str) -> dict[str, Any]:
    if not settings.gemini_api_key:
        raise RuntimeError("GEMINI_API_KEY is not configured.")

    prompt = _build_prompt(text)
    client = genai.Client(api_key=settings.gemini_api_key)

    rate_limited_models: list[str] = []

    for model_name in MODELS:
        logger.info("Trying model %s for document %s", model_name, document_id)
        last_parse_error: Exception | None = None

        for attempt in range(1, 4):
            try:
                response = client.models.generate_content(
                    model=model_name,
                    contents=prompt,
                )
                raw_output = (response.text or "").strip()
                parsed = _extract_json(raw_output)

                keywords = parsed.get("keywords", [])
                summary = parsed.get("summary")

                if not isinstance(keywords, list) or len(keywords) != 10:
                    raise ValueError("Gemini response must contain exactly 10 keywords.")
                if not isinstance(summary, str) or not summary.strip():
                    raise ValueError("Gemini response must contain a non-empty summary.")

                return {
                    "document_id": document_id,
                    "keywords": [str(keyword).strip() for keyword in keywords],
                    "summary": summary.strip(),
                    "model_used": model_name,
                }
            except (ResourceExhausted, TooManyRequests) as exc:
                logger.warning(
                    "Model %s is rate limited for document %s: %s",
                    model_name,
                    document_id,
                    exc,
                )
                rate_limited_models.append(model_name)
                break
            except ClientError as exc:
                error_code = getattr(exc, "code", None)

                # Skip unavailable/unsupported models and try next candidate.
                if error_code == 404:
                    logger.warning(
                        "Model %s not available for generate_content, trying next model. Error: %s",
                        model_name,
                        exc,
                    )
                    last_parse_error = None
                    break

                # If model quota is exhausted, continue with the next model.
                if error_code == 429:
                    logger.warning(
                        "Model %s hit quota/rate limit, trying next model. Error: %s",
                        model_name,
                        exc,
                    )
                    rate_limited_models.append(model_name)
                    last_parse_error = None
                    break

                last_parse_error = exc
                logger.warning(
                    "Model %s failed (attempt %s/3) for document %s: %s",
                    model_name,
                    attempt,
                    document_id,
                    exc,
                )
                raise
            except ServerError as exc:
                # 503 UNAVAILABLE: transient overload; retry with backoff, then next model.
                if exc.code == 503:
                    logger.warning(
                        "Model %s unavailable (503), attempt %s/3 for document %s: %s",
                        model_name,
                        attempt,
                        document_id,
                        exc,
                    )
                    if attempt < 3:
                        delay = min(2**attempt, 45)
                        time.sleep(delay)
                        continue
                    logger.warning(
                        "Model %s still returned 503 after retries, trying next model.",
                        model_name,
                    )
                    last_parse_error = None
                    break
                last_parse_error = exc
                logger.warning(
                    "Model %s server error (attempt %s/3) for document %s: %s",
                    model_name,
                    attempt,
                    document_id,
                    exc,
                )
                raise
            except Exception as exc:
                last_parse_error = exc
                logger.warning(
                    "Model %s failed (attempt %s/3) for document %s: %s",
                    model_name,
                    attempt,
                    document_id,
                    exc,
                )

                # Keep retry behavior for parse/output validation issues only.
                if isinstance(exc, (ValueError, json.JSONDecodeError)) and attempt < 3:
                    continue

                raise

        if last_parse_error is not None:
            raise RuntimeError(f"Gemini analysis failed on model {model_name}: {last_parse_error}")

    if len(rate_limited_models) == len(MODELS):
        raise RuntimeError("All models are rate limited, try again later")

    raise RuntimeError("Gemini analysis failed unexpectedly.")


def check_connection() -> bool:
    if not settings.gemini_api_key:
        return False

    try:
        client = genai.Client(api_key=settings.gemini_api_key)
        _ = list(client.models.list())
        return True
    except Exception:
        return False
