export interface User {
  id: string;
  email: string;
  fullName: string;
  createdAt: string;
}

export interface Document {
  id: string;
  title: string;
  fileName: string;
  fileType: "PDF" | "DOCX";
  summary: string | null;
  keywords: string[];
  status: "Pending" | "Processing" | "Completed" | "Failed";
  modelUsed: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface SearchResult {
  id: string;
  title: string;
  fileName: string;
  fileType: string;
  summary: string | null;
  keywords: string[];
  status: string;
  hybridScore: number;
  createdAt: string;
}

export interface ApiResponse<T> {
  success: boolean;
  data: T;
  message: string;
}
