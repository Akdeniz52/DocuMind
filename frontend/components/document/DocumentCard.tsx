import Link from "next/link";
import { FileText, Trash2 } from "lucide-react";
import { formatDate } from "@/lib/utils";
import type { Document } from "@/types";
import { Button, buttonVariants } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import { Checkbox } from "@/components/ui/checkbox";
import KeywordBadge from "@/components/document/KeywordBadge";
import { cn } from "@/lib/utils";

interface DocumentCardProps {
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

export default function DocumentCard({
  document,
  selected,
  onToggleSelect,
  onDelete,
}: DocumentCardProps) {
  const fileColor = document.fileType === "PDF" ? "text-red-500" : "text-blue-500";

  return (
    <Card
      className={cn(
        "relative overflow-hidden pt-1 transition hover:shadow-md",
        selected && "ring-2 ring-primary/50 ring-offset-2 ring-offset-background"
      )}
    >
      <div
        className={cn(
          "absolute left-3 top-3 z-10 rounded-md border bg-background p-1 shadow-md",
          selected
            ? "border-primary ring-2 ring-primary/30"
            : "border-border ring-1 ring-border/80"
        )}
      >
        <Checkbox
          checked={selected}
          onCheckedChange={() => onToggleSelect(document.id)}
          aria-label="Belgeyi sec"
        />
      </div>
      <Button
        type="button"
        variant="outline"
        size="icon"
        className={cn(
          "absolute right-2 top-2 z-10 h-9 w-9 shrink-0 border-border bg-background shadow-md",
          "hover:border-destructive/50 hover:bg-destructive/10 hover:text-destructive"
        )}
        onClick={() => onDelete(document.id)}
        aria-label="Belgeyi sil"
      >
        <Trash2 className="h-4 w-4" />
      </Button>

      <CardHeader className="pb-3 pl-11 pr-14 pt-3">
        <div className="flex items-start gap-2 min-w-0">
          <FileText className={`mt-0.5 h-5 w-5 shrink-0 ${fileColor}`} />
          <CardTitle className="line-clamp-2 text-base leading-tight">{document.title}</CardTitle>
        </div>
      </CardHeader>
      <CardContent className="space-y-4">
        <div className="flex items-center justify-between gap-2">
          <p className="text-xs text-muted-foreground">{formatDate(document.createdAt)}</p>
          <Badge className={statusColors[document.status]}>{document.status}</Badge>
        </div>
        <div className="flex flex-wrap gap-2">
          {document.keywords.slice(0, 3).map((keyword, index) => (
            <KeywordBadge key={keyword} keyword={keyword} index={index} />
          ))}
        </div>
        <Link href={`/belge/${document.id}`} className={cn(buttonVariants({ className: "w-full" }))}>
          Detaylari Gor
        </Link>
      </CardContent>
    </Card>
  );
}
