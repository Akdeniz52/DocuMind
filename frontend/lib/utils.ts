import { clsx, type ClassValue } from "clsx"
import { twMerge } from "tailwind-merge"
import type { Document } from "@/types";

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs))
}

const fileTypeMap: Record<number, Document["fileType"]> = {
  0: "PDF",
  1: "DOCX",
};

const statusMap: Record<number, Document["status"]> = {
  0: "Pending",
  1: "Processing",
  2: "Completed",
  3: "Failed",
};

export function mapFileType(value: number | string): Document["fileType"] {
  if (typeof value === "string" && (value === "PDF" || value === "DOCX")) {
    return value;
  }

  return fileTypeMap[value as number] ?? "PDF";
}

export function mapDocumentStatus(value: number | string): Document["status"] {
  if (
    typeof value === "string" &&
    (value === "Pending" || value === "Processing" || value === "Completed" || value === "Failed")
  ) {
    return value;
  }

  return statusMap[value as number] ?? "Pending";
}

export function formatDate(dateValue: string) {
  return new Date(dateValue).toLocaleString("tr-TR", {
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
}
