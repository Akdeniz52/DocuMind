"use client";

import Link from "next/link";
import { useEffect } from "react";
import { useRouter } from "next/navigation";
import Navbar from "@/components/layout/Navbar";
import { buttonVariants } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { cn } from "@/lib/utils";

const features = ["PDF & DOCX Destegi", "AI Destekli Ozet", "Akilli Keyword Cikarma"];

export default function Home() {
  const router = useRouter();

  useEffect(() => {
    const token = localStorage.getItem("token");
    if (token) {
      router.push("/dashboard");
    }
  }, [router]);

  return (
    <>
      <Navbar />
      <main className="mx-auto flex min-h-[calc(100vh-4rem)] w-full max-w-6xl flex-col justify-center gap-10 px-4 py-10">
        <section className="space-y-5 text-center">
          <h1 className="text-4xl font-bold tracking-tight sm:text-5xl">DocuMind</h1>
          <p className="mx-auto max-w-2xl text-muted-foreground">
            PDF ve DOCX belgelerinizi yukleyin, AI destekli ozet ve keyword cikarimi ile kolayca
            yonetin.
          </p>
          <div className="flex justify-center gap-3">
            <Link href="/giris" className={cn(buttonVariants({ variant: "default" }))}>
              Giris Yap
            </Link>
            <Link href="/kayit" className={cn(buttonVariants({ variant: "outline" }))}>
              Kayit Ol
            </Link>
          </div>
        </section>

        <section className="grid gap-4 md:grid-cols-3">
          {features.map((feature) => (
            <Card key={feature} className="transition hover:shadow-md">
              <CardHeader>
                <CardTitle className="text-lg">{feature}</CardTitle>
              </CardHeader>
              <CardContent className="text-sm text-muted-foreground">
                Bu ozellik ile belgelerinizi daha hizli ve verimli yonetebilirsiniz.
              </CardContent>
            </Card>
          ))}
        </section>
      </main>
    </>
  );
}
