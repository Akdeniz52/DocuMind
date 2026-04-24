"use client";

import { Loader2, UploadCloud } from "lucide-react";
import { useDropzone } from "react-dropzone";
import { Button } from "@/components/ui/button";

interface UploadZoneProps {
  onUpload: (file: File) => Promise<void> | void;
  uploading?: boolean;
  progress?: number;
  error?: string | null;
}

export default function UploadZone({ onUpload, uploading, progress = 0, error }: UploadZoneProps) {
  const { getRootProps, getInputProps, isDragActive, open } = useDropzone({
    onDrop: async (acceptedFiles) => {
      if (acceptedFiles[0]) {
        await onUpload(acceptedFiles[0]);
      }
    },
    accept: {
      "application/pdf": [".pdf"],
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document": [".docx"],
    },
    multiple: false,
    noClick: true,
  });

  return (
    <div className="space-y-3">
      <div
        {...getRootProps()}
        className={`rounded-lg border-2 border-dashed p-8 text-center transition ${
          isDragActive ? "border-primary bg-primary/5" : "border-muted-foreground/30"
        }`}
      >
        <input {...getInputProps()} />
        <UploadCloud className="mx-auto mb-3 h-8 w-8 text-muted-foreground" />
        <p className="text-sm font-medium">PDF veya DOCX dosyasini buraya surukleyin</p>
        <p className="mt-1 text-xs text-muted-foreground">veya bilgisayardan secin</p>
        <Button type="button" className="mt-4" variant="secondary" onClick={open}>
          Dosya Sec
        </Button>
      </div>

      {uploading ? (
        <div className="flex items-center gap-2 text-sm text-muted-foreground">
          <Loader2 className="h-4 w-4 animate-spin" />
          Yukleniyor... %{progress}
        </div>
      ) : null}

      {error ? <p className="text-sm text-destructive">{error}</p> : null}
    </div>
  );
}
