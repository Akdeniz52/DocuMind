"use client";

import Link from "next/link";
import { useCallback, useEffect, useMemo, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import { ArrowLeft, ExternalLink, FileText } from "lucide-react";
import Navbar from "@/components/layout/Navbar";
import KeywordBadge from "@/components/document/KeywordBadge";
import { useAuth } from "@/hooks/useAuth";
import { documentService } from "@/services/documentService";
import type { Document } from "@/types";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Skeleton } from "@/components/ui/skeleton";
import { cn, formatDate } from "@/lib/utils";
import { Button, buttonVariants } from "@/components/ui/button";

const statusConfig: Record<Document["status"], { label: string; className: string }> = {
  Pending: {
    label: "Isleniyor",
    className: "bg-yellow-100 text-yellow-700 dark:bg-yellow-900/40 dark:text-yellow-300",
  },
  Processing: {
    label: "Isleniyor",
    className: "bg-yellow-100 text-yellow-700 dark:bg-yellow-900/40 dark:text-yellow-300",
  },
  Completed: {
    label: "Tamamlandi",
    className: "bg-emerald-100 text-emerald-700 dark:bg-emerald-900/40 dark:text-emerald-300",
  },
  Failed: {
    label: "Hata",
    className: "bg-red-100 text-red-700 dark:bg-red-900/40 dark:text-red-300",
  },
};

export default function DocumentDetailPage() {
  const params = useParams<{ id: string }>();
  const id = useMemo(() => params.id, [params.id]);
  const router = useRouter();
  const { user, loading: authLoading, isAuthenticated, logout } = useAuth();
  const [document, setDocument] = useState<Document | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [filePreviewUrl, setFilePreviewUrl] = useState<string | null>(null);
  const [fileLoading, setFileLoading] = useState(false);
  const [fileError, setFileError] = useState<string | null>(null);

  const fetchDetail = useCallback(async () => {
    try {
      const data = await documentService.getDocument(id);
      setDocument(data);
    } catch {
      setError("Belge detayi alinamadi.");
    } finally {
      setLoading(false);
    }
  }, [id]);

  useEffect(() => {
    if (!authLoading && !isAuthenticated) {
      router.push("/giris");
    }
  }, [authLoading, isAuthenticated, router]);

  useEffect(() => {
    fetchDetail();
  }, [fetchDetail]);

  useEffect(() => {
    if (!document || (document.status !== "Processing" && document.status !== "Pending")) return;

    const interval = setInterval(async () => {
      const data = await documentService.getDocument(id);
      setDocument(data);
    }, 3000);

    return () => clearInterval(interval);
  }, [document, id]);

  useEffect(() => {
    return () => {
      if (filePreviewUrl) URL.revokeObjectURL(filePreviewUrl);
    };
  }, [filePreviewUrl]);

  const loadFile = useCallback(async () => {
    if (!document) return;
    setFileError(null);
    setFileLoading(true);
    try {
      const blob = await documentService.fetchDocumentFile(document.id);
      const url = URL.createObjectURL(blob);
      if (document.fileType === "PDF") {
        setFilePreviewUrl((prev) => {
          if (prev) URL.revokeObjectURL(prev);
          return url;
        });
      } else {
        const a = window.document.createElement("a");
        a.href = url;
        a.download = document.fileName;
        a.rel = "noopener";
        window.document.body.appendChild(a);
        a.click();
        a.remove();
        URL.revokeObjectURL(url);
      }
    } catch (e) {
      setFileError(e instanceof Error ? e.message : "Dosya yuklenemedi.");
    } finally {
      setFileLoading(false);
    }
  }, [document]);

  const openPdfInNewTab = useCallback(() => {
    if (!filePreviewUrl) return;
    window.open(filePreviewUrl, "_blank", "noopener,noreferrer");
  }, [filePreviewUrl]);

  return (
    <>
      <Navbar user={user} onLogout={logout} />
      <main className="mx-auto w-full max-w-5xl space-y-6 px-4 py-6">
        <Link
          href="/dashboard"
          className={cn(buttonVariants({ variant: "ghost", className: "w-fit gap-2" }))}
        >
          <ArrowLeft className="h-4 w-4" />
          Dashboarda Don
        </Link>

        {loading ? (
          <div className="space-y-4">
            <Skeleton className="h-8 w-80" />
            <Skeleton className="h-40 w-full" />
            <Skeleton className="h-28 w-full" />
          </div>
        ) : error || !document ? (
          <p className="text-destructive">{error ?? "Belge bulunamadi."}</p>
        ) : (
          <>
            <div className="space-y-2">
              <h1 className="text-2xl font-bold">{document.title}</h1>
              <p className="text-sm text-muted-foreground">{formatDate(document.createdAt)}</p>
              <Badge className={statusConfig[document.status].className}>
                {statusConfig[document.status].label}
              </Badge>
            </div>

            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2">
                  <FileText className="h-5 w-5" />
                  Belge dosyasi
                </CardTitle>
              </CardHeader>
              <CardContent className="space-y-3">
                <button
                  type="button"
                  onClick={loadFile}
                  disabled={fileLoading}
                  className="w-full rounded-lg border bg-muted/40 px-3 py-2 text-left text-sm font-medium transition hover:bg-muted disabled:opacity-50"
                >
                  <span className="line-clamp-2 break-all">{document.fileName}</span>
                  <span className="mt-1 block text-xs font-normal text-muted-foreground">
                    {fileLoading
                      ? "Yukleniyor..."
                      : document.fileType === "PDF"
                        ? "Tikla: PDF onizleme veya yeni sekme"
                        : "Tikla: DOCX indir (Word ile ac)"}
                  </span>
                </button>
                {fileError ? <p className="text-sm text-destructive">{fileError}</p> : null}
                {document.fileType === "PDF" && filePreviewUrl ? (
                  <div className="space-y-2">
                    <div className="flex flex-wrap gap-2">
                      <Button type="button" variant="outline" size="sm" onClick={openPdfInNewTab}>
                        <ExternalLink className="mr-1 h-4 w-4" />
                        Yeni sekmede ac
                      </Button>
                    </div>
                    <div className="overflow-hidden rounded-lg border bg-muted/30">
                      <iframe
                        title="PDF onizleme"
                        src={filePreviewUrl}
                        className="h-[min(70vh,800px)] w-full"
                      />
                    </div>
                  </div>
                ) : null}
                {document.fileType === "DOCX" ? (
                  <p className="text-xs text-muted-foreground">
                    DOCX formati tarayicide dogrudan acilmaz; tiklayinca dosya indirilir.
                  </p>
                ) : null}
              </CardContent>
            </Card>

            <Card>
              <CardHeader>
                <CardTitle>Keywords</CardTitle>
              </CardHeader>
              <CardContent className="flex flex-wrap gap-2">
                {document.keywords.map((keyword, index) => (
                  <KeywordBadge key={keyword} keyword={keyword} index={index} />
                ))}
              </CardContent>
            </Card>

            <Card>
              <CardHeader>
                <CardTitle>Ozet</CardTitle>
              </CardHeader>
              <CardContent>
                <p className="whitespace-pre-line text-sm text-muted-foreground">
                  {document.summary ?? "Belge henuz isleniyor."}
                </p>
                <p className="mt-4 text-xs text-muted-foreground">
                  Model: {document.modelUsed ?? "Bilinmiyor"}
                </p>
              </CardContent>
            </Card>
          </>
        )}
      </main>
    </>
  );
}
