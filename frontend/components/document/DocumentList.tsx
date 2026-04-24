import type { Document } from "@/types";
import {
  Table,
  TableBody,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table";
import { Checkbox } from "@/components/ui/checkbox";
import { cn } from "@/lib/utils";
import DocumentRow from "@/components/document/DocumentRow";

interface DocumentListProps {
  documents: Document[];
  selectedIds: Set<string>;
  onToggleSelect: (id: string) => void;
  onSelectAll: () => void;
  onClearSelection: () => void;
  allSelected: boolean;
  onDelete: (id: string) => void;
}

export default function DocumentList({
  documents,
  selectedIds,
  onToggleSelect,
  onSelectAll,
  onClearSelection,
  allSelected,
  onDelete,
}: DocumentListProps) {
  return (
    <div className="overflow-x-auto rounded-lg border">
      <Table>
        <TableHeader>
          <TableRow>
            <TableHead className="w-12">
              <div
                className={cn(
                  "inline-flex rounded-md border bg-muted/80 p-1 shadow-md",
                  allSelected && documents.length > 0
                    ? "border-primary ring-2 ring-primary/25"
                    : "border-border ring-1 ring-border/70"
                )}
              >
                <Checkbox
                  checked={allSelected && documents.length > 0}
                  onCheckedChange={(checked) => {
                    if (checked === true) onSelectAll();
                    else onClearSelection();
                  }}
                  aria-label="Tumunu sec"
                />
              </div>
            </TableHead>
            <TableHead>Baslik</TableHead>
            <TableHead>Tarih</TableHead>
            <TableHead>Durum</TableHead>
            <TableHead>Keyword</TableHead>
            <TableHead className="min-w-[140px]">Islem</TableHead>
          </TableRow>
        </TableHeader>
        <TableBody>
          {documents.map((document) => (
            <DocumentRow
              key={document.id}
              document={document}
              selected={selectedIds.has(document.id)}
              onToggleSelect={onToggleSelect}
              onDelete={onDelete}
            />
          ))}
        </TableBody>
      </Table>
    </div>
  );
}
