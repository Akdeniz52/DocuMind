"use client";

import { useCallback, useEffect, useState } from "react";
import { AxiosError } from "axios";
import { documentService } from "@/services/documentService";
import type { Document } from "@/types";

function toTurkishError(error: unknown, fallback: string) {
  const axiosError = error as AxiosError<{ message?: string }>;
  return axiosError.response?.data?.message ?? fallback;
}

export function useDocuments() {
  const [documents, setDocuments] = useState<Document[]>([]);
  const [loading, setLoading] = useState(true);
  const [uploading, setUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [error, setError] = useState<string | null>(null);

  const fetchDocuments = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await documentService.getDocuments();
      setDocuments(data);
    } catch (err) {
      setError(toTurkishError(err, "Belgeler yuklenemedi."));
    } finally {
      setLoading(false);
    }
  }, []);

  const upload = useCallback(async (file: File) => {
    setUploading(true);
    setError(null);
    setUploadProgress(0);

    try {
      await documentService.uploadDocument(file, setUploadProgress);
      await fetchDocuments();
    } catch (err) {
      setError(toTurkishError(err, "Belge yuklenemedi."));
      throw err;
    } finally {
      setUploading(false);
    }
  }, [fetchDocuments]);

  const remove = useCallback(async (id: string) => {
    setError(null);
    try {
      await documentService.deleteDocument(id);
      setDocuments((prev) => prev.filter((item) => item.id !== id));
    } catch (err) {
      setError(toTurkishError(err, "Belge silinemedi."));
    }
  }, []);

  const removeMany = useCallback(async (ids: string[]) => {
    if (ids.length === 0) return;
    setError(null);
    try {
      await Promise.all(ids.map((id) => documentService.deleteDocument(id)));
      setDocuments((prev) => prev.filter((item) => !ids.includes(item.id)));
    } catch (err) {
      setError(toTurkishError(err, "Belgeler silinemedi."));
    }
  }, []);

  useEffect(() => {
    fetchDocuments();
  }, [fetchDocuments]);

  return {
    documents,
    loading,
    uploading,
    uploadProgress,
    error,
    fetchDocuments,
    upload,
    remove,
    removeMany,
    setDocuments,
  };
}
