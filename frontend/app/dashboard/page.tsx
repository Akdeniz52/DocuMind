"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { Search } from "lucide-react";
import Navbar from "@/components/layout/Navbar";
import UploadZone from "@/components/document/UploadZone";
import ViewToggle from "@/components/document/ViewToggle";
import DocumentGrid from "@/components/document/DocumentGrid";
import DocumentList from "@/components/document/DocumentList";
import SearchResultCard from "@/components/document/SearchResultCard";
import { useAuth } from "@/hooks/useAuth";
import { useDocuments } from "@/hooks/useDocuments";
import { useSearch } from "@/hooks/useSearch";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Skeleton } from "@/components/ui/skeleton";

type DeleteTarget =
  | { mode: "single"; id: string }
  | { mode: "bulk"; ids: string[] }
  | null;

export default function DashboardPage() {
  const router = useRouter();
  const { user, loading: authLoading, isAuthenticated, logout } = useAuth();
  const { documents, loading, uploading, uploadProgress, error, upload, remove, removeMany } =
    useDocuments();
  const { query, setQuery, results, searching, error: searchError, isSearchActive } = useSearch();
  const [view, setView] = useState<"grid" | "list">("grid");
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [deleteTarget, setDeleteTarget] = useState<DeleteTarget>(null);

  const allSelected = useMemo(
    () => documents.length > 0 && selectedIds.size === documents.length,
    [documents.length, selectedIds.size]
  );

  const toggleSelect = useCallback((id: string) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }, []);

  const selectAll = useCallback(() => {
    setSelectedIds(new Set(documents.map((d) => d.id)));
  }, [documents]);

  const clearSelection = useCallback(() => {
    setSelectedIds(new Set());
  }, []);

  useEffect(() => {
    setSelectedIds((prev) => {
      const valid = new Set(documents.map((d) => d.id));
      const next = new Set(Array.from(prev).filter((id) => valid.has(id)));
      return next.size === prev.size ? prev : next;
    });
  }, [documents]);

  useEffect(() => {
    if (!authLoading && !isAuthenticated) {
      router.push("/giris");
    }
  }, [authLoading, isAuthenticated, router]);

  if (authLoading) {
    return <div className="p-6">Yukleniyor...</div>;
  }

  const confirmDelete = async () => {
    if (!deleteTarget) return;
    if (deleteTarget.mode === "single") {
      await remove(deleteTarget.id);
      setSelectedIds((prev) => {
        const next = new Set(prev);
        next.delete(deleteTarget.id);
        return next;
      });
    } else {
      await removeMany(deleteTarget.ids);
      clearSelection();
    }
    setDeleteTarget(null);
  };

  const selectionCount = selectedIds.size;

  return (
    <>
      <Navbar user={user} onLogout={logout} />
      <main className="mx-auto w-full max-w-6xl space-y-6 px-4 py-6">
        <div className="space-y-2">
          <label htmlFor="dashboard-search" className="text-sm font-medium text-muted-foreground">
            Semantik Arama
          </label>
          <div className="relative">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
            <Input
              id="dashboard-search"
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              placeholder="Belgelerinizde arama yapin..."
              className="h-10 pl-9"
            />
          </div>
          {query.trim().length > 0 && query.trim().length < 2 ? (
            <p className="text-xs text-muted-foreground">Arama yapmak icin en az 2 karakter girin.</p>
          ) : null}
        </div>

        {!isSearchActive ? (
          <>
            <UploadZone
              onUpload={upload}
              uploading={uploading}
              progress={uploadProgress}
              error={error}
            />

            <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
              <h2 className="text-xl font-semibold">Belgeler</h2>
              <div className="flex flex-wrap items-center gap-2">
                {selectionCount > 0 ? (
                  <>
                    <span className="text-sm text-muted-foreground">{selectionCount} secildi</span>
                    <Button
                      variant="destructive"
                      size="sm"
                      onClick={() =>
                        setDeleteTarget({ mode: "bulk", ids: Array.from(selectedIds) })
                      }
                    >
                      Secilenleri sil
                    </Button>
                    <Button variant="outline" size="sm" onClick={clearSelection}>
                      Secimi kaldir
                    </Button>
                  </>
                ) : null}
                <ViewToggle view={view} onChange={setView} />
              </div>
            </div>

            {uploading ? <p className="text-sm text-muted-foreground">Isleniyor...</p> : null}

            {loading ? (
              <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                {Array.from({ length: 6 }).map((_, index) => (
                  <Skeleton key={index} className="h-48 w-full" />
                ))}
              </div>
            ) : documents.length === 0 ? (
              <div className="rounded-lg border p-10 text-center text-muted-foreground">
                Henuz belge yuklenmedi
              </div>
            ) : view === "grid" ? (
              <DocumentGrid
                documents={documents}
                selectedIds={selectedIds}
                onToggleSelect={toggleSelect}
                onDelete={(id) => setDeleteTarget({ mode: "single", id })}
              />
            ) : (
              <DocumentList
                documents={documents}
                selectedIds={selectedIds}
                onToggleSelect={toggleSelect}
                onSelectAll={selectAll}
                onClearSelection={clearSelection}
                allSelected={allSelected}
                onDelete={(id) => setDeleteTarget({ mode: "single", id })}
              />
            )}
          </>
        ) : (
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <h2 className="text-xl font-semibold">Arama Sonuclari</h2>
              {searching ? (
                <span className="text-sm text-muted-foreground">Araniyor...</span>
              ) : (
                <span className="text-sm text-muted-foreground">{results.length} sonuc bulundu</span>
              )}
            </div>

            {searchError ? (
              <div className="rounded-lg border border-destructive/40 bg-destructive/5 p-4 text-sm text-destructive">
                {searchError}
              </div>
            ) : null}

            {searching ? (
              <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                {Array.from({ length: 6 }).map((_, index) => (
                  <Skeleton key={index} className="h-56 w-full" />
                ))}
              </div>
            ) : results.length === 0 ? (
              <div className="rounded-lg border p-10 text-center text-muted-foreground">
                Sonuc bulunamadi
              </div>
            ) : (
              <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                {results.map((result) => (
                  <SearchResultCard key={result.id} result={result} />
                ))}
              </div>
            )}
          </div>
        )}

        <Dialog open={deleteTarget !== null} onOpenChange={(open) => !open && setDeleteTarget(null)}>
          <DialogContent>
            <DialogHeader>
              <DialogTitle>
                {deleteTarget?.mode === "bulk"
                  ? `${deleteTarget.ids.length} belge silinsin mi?`
                  : "Bu belge silinsin mi?"}
              </DialogTitle>
              <DialogDescription>Bu islem geri alinamaz.</DialogDescription>
            </DialogHeader>
            <DialogFooter>
              <Button variant="outline" onClick={() => setDeleteTarget(null)}>
                Iptal
              </Button>
              <Button variant="destructive" onClick={confirmDelete}>
                Sil
              </Button>
            </DialogFooter>
          </DialogContent>
        </Dialog>
      </main>
    </>
  );
}
