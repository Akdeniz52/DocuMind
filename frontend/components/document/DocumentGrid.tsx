import type { Document } from "@/types";
import DocumentCard from "@/components/document/DocumentCard";

interface DocumentGridProps {
  documents: Document[];
  selectedIds: Set<string>;
  onToggleSelect: (id: string) => void;
  onDelete: (id: string) => void;
}

export default function DocumentGrid({
  documents,
  selectedIds,
  onToggleSelect,
  onDelete,
}: DocumentGridProps) {
  return (
    <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      {documents.map((document) => (
        <DocumentCard
          key={document.id}
          document={document}
          selected={selectedIds.has(document.id)}
          onToggleSelect={onToggleSelect}
          onDelete={onDelete}
        />
      ))}
    </div>
  );
}
