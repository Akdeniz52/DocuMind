import logging

from sentence_transformers import SentenceTransformer

logger = logging.getLogger(__name__)

MODEL_NAME = "paraphrase-multilingual-MiniLM-L12-v2"
_model: SentenceTransformer | None = None


def load_model() -> None:
    global _model
    logger.info("Loading embedding model: %s", MODEL_NAME)
    _model = SentenceTransformer(MODEL_NAME)
    logger.info("Embedding model loaded successfully.")


def generate_embedding(text: str) -> list[float]:
    """
    Verilen metni embedding vektörüne çevirir.
    Döndürdüğü liste 384 boyutlu float array.
    """
    if _model is None:
        raise RuntimeError("Embedding model is not loaded.")
    embedding = _model.encode(text)
    return embedding.tolist()
