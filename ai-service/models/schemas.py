from typing import Literal

from pydantic import BaseModel


class ProcessRequest(BaseModel):
    document_id: str
    file_path: str
    file_type: Literal["PDF", "DOCX"]
    file_name: str


class ProcessResponse(BaseModel):
    document_id: str
    keywords: list[str]
    summary: str | None
    success: bool
    error: str | None
    model_used: str | None = None
    embedding: list[float] | None = None


class EmbedRequest(BaseModel):
    text: str


class EmbedResponse(BaseModel):
    embedding: list[float]
    success: bool
    error: str | None = None
