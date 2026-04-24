"use client";

import { useEffect, useMemo, useState } from "react";
import { AxiosError } from "axios";
import { documentService } from "@/services/documentService";
import type { SearchResult } from "@/types";

function toTurkishError(error: unknown, fallback: string) {
  const axiosError = error as AxiosError<{ message?: string }>;
  return axiosError.response?.data?.message ?? fallback;
}

export function useSearch() {
  const [query, setQuery] = useState("");
  const [results, setResults] = useState<SearchResult[]>([]);
  const [searching, setSearching] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const trimmedQuery = query.trim();
  const isSearchActive = trimmedQuery.length >= 2;

  useEffect(() => {
    if (!isSearchActive) {
      setResults([]);
      setSearching(false);
      setError(null);
      return;
    }

    const timeoutId = window.setTimeout(async () => {
      try {
        setSearching(true);
        setError(null);
        const data = await documentService.searchDocuments(trimmedQuery);
        setResults(data);
      } catch (err) {
        setError(toTurkishError(err, "Arama yapilamadi."));
        setResults([]);
      } finally {
        setSearching(false);
      }
    }, 400);

    return () => {
      window.clearTimeout(timeoutId);
    };
  }, [isSearchActive, trimmedQuery]);

  return useMemo(
    () => ({
      query,
      setQuery,
      results,
      searching,
      error,
      isSearchActive,
    }),
    [error, isSearchActive, query, results, searching]
  );
}
