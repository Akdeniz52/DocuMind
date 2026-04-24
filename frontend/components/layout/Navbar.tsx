"use client";

import Link from "next/link";
import { LogOut } from "lucide-react";
import ThemeToggle from "@/components/layout/ThemeToggle";
import { Button } from "@/components/ui/button";
import type { User } from "@/types";

interface NavbarProps {
  user?: User | null;
  onLogout?: () => void;
}

export default function Navbar({ user, onLogout }: NavbarProps) {
  return (
    <header className="border-b bg-background/80 backdrop-blur">
      <div className="mx-auto flex h-16 w-full max-w-6xl items-center justify-between px-4">
        <Link href="/" className="text-lg font-semibold tracking-tight">
          DocuMind
        </Link>

        <div className="flex items-center gap-3">
          {user ? <span className="text-sm text-muted-foreground">{user.fullName}</span> : null}
          <ThemeToggle />
          {user && onLogout ? (
            <Button variant="outline" onClick={onLogout} className="gap-2">
              <LogOut className="h-4 w-4" />
              Cikis
            </Button>
          ) : null}
        </div>
      </div>
    </header>
  );
}
