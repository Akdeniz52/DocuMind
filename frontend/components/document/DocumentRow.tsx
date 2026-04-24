import Link from "next/link";
import { FileText, Trash2 } from "lucide-react";
import { formatDate } from "@/lib/utils";
import type { Document } from "@/types";
import { Badge } from "@/components/ui/badge";
import { Button, buttonVariants } from "@/components/ui/button";
import { Checkbox } from "@/components/ui/checkbox";
import { TableCell, TableRow } from "@/components/ui/table";
import KeywordBadge from "@/components/document/KeywordBadge";
import { cn } from "@/lib/utils";

interface DocumentRowProps {
  document: Document;
  selected: boolean;
  onToggleSelect: (id: string) => void;
  onDelete: (id: string) => void;
}

const statusColors: Record<Document["status"], string> = {
  Pending: "bg-yellow-100 text-yellow-700 dark:bg-yellow-900/40 dark:text-yellow-300",
  Processing: "bg-yellow-100 text-yellow-700 dark:bg-yellow-900/40 dark:text-yellow-300",
  Completed: "bg-emerald-100 text-emerald-700 dark:bg-emerald-900/40 dark:text-emerald-300",
  Failed: "bg-red-100 text-red-700 dark:bg-red-900/40 dark:text-red-300",
};

export default function DocumentRow({
  document,
  selected,
  onToggleSelect,
  onDelete,
}: DocumentRowProps) {
  const fileColor = document.fileType === "PDF" ? "text-red-500" : "text-blue-500";
  return (
    <TableRow
      data-state={selected ? "selected" : undefined}
      className={cn(selected && "bg-primary/[0.06]")}
    >
      <TableCell className="w-12 align-middle">
        <div
          className={cn(
            "inline-flex rounded-md border bg-background p-1 shadow-md",
            selected
              ? "border-primary ring-2 ring-primary/30"
              : "border-border ring-1 ring-border/70"
          )}
        >
          <Checkbox
            checked={selected}
            onCheckedChange={() => onToggleSelect(document.id)}
            aria-label="Belgeyi sec"
          />
        </div>
      </TableCell>
      <TableCell>
        <div className="flex items-center gap-2">
          <FileText className={`h-5 w-5 shrink-0 ${fileColor}`} />
          <span className="line-clamp-2 font-medium">{document.title}</span>
        </div>
      </TableCell>
      <TableCell className="whitespace-nowrap text-sm text-muted-foreground">
        {formatDate(document.createdAt)}
      </TableCell>
      <TableCell>
        <Badge className={statusColors[document.status]}>{document.status}</Badge>
      </TableCell>
      <TableCell>
        <div className="flex max-w-[220px] flex-wrap gap-1">
          {document.keywords.slice(0, 3).map((keyword, index) => (
            <KeywordBadge key={keyword} keyword={keyword} index={index} />
          ))}
        </div>
      </TableCell>
      <TableCell>
        <div className="flex flex-wrap items-center gap-2">
          <Link
            href={`/belge/${document.id}`}
            className={cn(buttonVariants({ size: "sm", variant: "outline" }))}
          >
            Detay
          </Link>
          <Button
            type="button"
            size="icon"
            variant="outline"
            className="shrink-0 border-border bg-background shadow-sm text-destructive hover:border-destructive/50 hover:bg-destructive/10"
            onClick={() => onDelete(document.id)}
            aria-label="Belgeyi sil"
          >
            <Trash2 className="h-4 w-4" />
          </Button>
        </div>
      </TableCell>
    </TableRow>
  );
}
