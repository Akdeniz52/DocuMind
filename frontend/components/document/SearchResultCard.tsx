import Link from "next/link";
import { FileText } from "lucide-react";
import { formatDate } from "@/lib/utils";
import type { SearchResult } from "@/types";
import { buttonVariants } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Badge } from "@/components/ui/badge";
import KeywordBadge from "@/components/document/KeywordBadge";
import { cn } from "@/lib/utils";

interface SearchResultCardProps {
  result: SearchResult;
}

export default function SearchResultCard({ result }: SearchResultCardProps) {
  const fileColor = result.fileType === "PDF" ? "text-red-500" : "text-blue-500";
  const matchPercent = Math.round(result.hybridScore * 100);

  return (
    <Card className="overflow-hidden pt-1 transition hover:shadow-md">
      <CardHeader className="pb-3 pt-3">
        <div className="flex items-start justify-between gap-3">
          <div className="flex min-w-0 items-start gap-2">
            <FileText className={`mt-0.5 h-5 w-5 shrink-0 ${fileColor}`} />
            <CardTitle className="line-clamp-2 text-base leading-tight">{result.title}</CardTitle>
          </div>
          <Badge variant="secondary">%{matchPercent} eslesti</Badge>
        </div>
      </CardHeader>
      <CardContent className="space-y-4">
        <p className="line-clamp-2 text-sm text-muted-foreground">
          {result.summary || "Ozet bulunmuyor."}
        </p>
        <div className="flex items-center justify-between gap-2">
          <p className="text-xs text-muted-foreground">{formatDate(result.createdAt)}</p>
          <Badge variant="outline">{result.status}</Badge>
        </div>
        <div className="flex flex-wrap gap-2">
          {result.keywords.slice(0, 3).map((keyword, index) => (
            <KeywordBadge key={`${result.id}-${keyword}`} keyword={keyword} index={index} />
          ))}
        </div>
        <Link href={`/belge/${result.id}`} className={cn(buttonVariants({ className: "w-full" }))}>
          Detaylari Gor
        </Link>
      </CardContent>
    </Card>
  );
}
