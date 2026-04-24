import logging
from contextlib import asynccontextmanager

import uvicorn
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from core.config import settings
from models.schemas import EmbedRequest, EmbedResponse, ProcessRequest, ProcessResponse
from services import docx_extractor, embedding_service, gemini_service, pdf_extractor

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s [%(name)s] %(message)s",
)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(_: FastAPI):
    if gemini_service.check_connection():
        logger.info("Gemini connection test passed on startup.")
    else:
        logger.error("Gemini connection test failed on startup. Service will continue running.")
    try:
        embedding_service.load_model()
    except Exception:
        logger.exception("Failed to load embedding model on startup.")
    yield


app = FastAPI(
    title="DocuMind AI Service",
    description="Extract text from PDF/DOCX and analyze with Gemini.",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5000",
        "http://localhost:7000",
        "http://localhost:5173",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.post("/embed", response_model=EmbedResponse)
async def embed_text(request: EmbedRequest) -> EmbedResponse:
    try:
        emb = embedding_service.generate_embedding(request.text)
        return EmbedResponse(embedding=emb, success=True, error=None)
    except Exception as exc:
        logger.exception("Embedding failed")
        return EmbedResponse(embedding=[], success=False, error=str(exc))


@app.get("/health")
async def health_check() -> dict[str, str]:
    gemini_status = "connected" if gemini_service.check_connection() else "error"
    return {"status": "ok", "gemini": gemini_status}


@app.post("/process", response_model=ProcessResponse)
async def process_document(request: ProcessRequest) -> ProcessResponse:
    try:
        if request.file_type == "PDF":
            extracted_text = pdf_extractor.extract_text(request.file_path)
        elif request.file_type == "DOCX":
            extracted_text = docx_extractor.extract_text(request.file_path)
        else:
            raise ValueError(f"Unsupported file type: {request.file_type}")

        analysis_result = gemini_service.analyze_document(
            text=extracted_text,
            document_id=request.document_id,
        )

        embedding = None
        try:
            embedding_text = (
                f"Başlık: {request.file_name}\n"
                f"Özet: {analysis_result['summary']}\n"
                f"Anahtar Kelimeler: {', '.join(analysis_result['keywords'])}"
            )
            embedding = embedding_service.generate_embedding(embedding_text)
        except Exception:
            logger.exception("Embedding generation failed for %s", request.document_id)

        return ProcessResponse(
            document_id=request.document_id,
            keywords=analysis_result["keywords"],
            summary=analysis_result["summary"],
            success=True,
            error=None,
            model_used=analysis_result.get("model_used"),
            embedding=embedding,
        )
    except Exception as exc:
        logger.exception("Document processing failed for %s", request.document_id)
        return ProcessResponse(
            document_id=request.document_id,
            keywords=[],
            summary=None,
            success=False,
            error=str(exc),
            model_used=None,
            embedding=None,
        )


if __name__ == "__main__":
    uvicorn.run("main:app", host=settings.host, port=settings.port, reload=True)
