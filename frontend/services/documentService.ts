import { isAxiosError } from "axios";
import api from "@/lib/axios";
import { mapDocumentStatus, mapFileType } from "@/lib/utils";
import type { ApiResponse, Document, SearchResult } from "@/types";

type RawDocument = Omit<Document, "status" | "fileType"> & {
  status: number | Document["status"];
  fileType: number | Document["fileType"];
};

function normalizeDocument(doc: RawDocument): Document {
  return {
    ...doc,
    status: mapDocumentStatus(doc.status),
    fileType: mapFileType(doc.fileType),
    modelUsed: doc.modelUsed ?? null,
  };
}

export const documentService = {
  async uploadDocument(file: File, onUploadProgress?: (progress: number) => void) {
    const formData = new FormData();
    formData.append("file", file);

    const response = await api.post<ApiResponse<{ documentId: string; status: string }>>(
      "/api/documents/upload",
      formData,
      {
        headers: { "Content-Type": "multipart/form-data" },
        onUploadProgress: (event) => {
          if (!onUploadProgress || !event.total) return;
          onUploadProgress(Math.round((event.loaded * 100) / event.total));
        },
      }
    );

    return response.data.data;
  },

  async getDocuments() {
    const response = await api.get<ApiResponse<RawDocument[]>>("/api/documents");
    return response.data.data.map(normalizeDocument);
  },

  async getDocument(id: string) {
    const response = await api.get<ApiResponse<RawDocument>>(`/api/documents/${id}`);
    return normalizeDocument(response.data.data);
  },

  /** Binary file for preview/download (requires auth). */
  async fetchDocumentFile(id: string): Promise<Blob> {
    try {
      const response = await api.get<Blob>(`/api/documents/${id}/file`, { responseType: "blob" });
      const contentType = response.headers["content-type"] ?? "";
      if (contentType.includes("application/json")) {
        const text = await (response.data as Blob).text();
        const parsed = JSON.parse(text) as { message?: string };
        throw new Error(parsed.message ?? "Dosya alinamadi.");
      }
      return response.data;
    } catch (err) {
      if (isAxiosError(err) && err.response?.data instanceof Blob) {
        const text = await err.response.data.text();
        let message = "Dosya alinamadi.";
        try {
          const parsed = JSON.parse(text) as { message?: string };
          if (parsed.message) message = parsed.message;
        } catch {
          /* keep default message */
        }
        throw new Error(message);
      }
      throw err;
    }
  },

  async deleteDocument(id: string) {
    await api.delete<ApiResponse<null>>(`/api/documents/${id}`);
  },

  async searchDocuments(query: string) {
    const response = await api.get<ApiResponse<SearchResult[]>>("/api/documents/search", {
      params: { q: query },
    });
    return response.data.data;
  },
};
