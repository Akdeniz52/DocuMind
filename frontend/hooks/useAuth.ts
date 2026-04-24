"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import { AxiosError } from "axios";
import { useRouter } from "next/navigation";
import { authService } from "@/services/authService";
import type { User } from "@/types";

function toTurkishError(error: unknown, fallback: string) {
  const axiosError = error as AxiosError<{ message?: string }>;
  return axiosError.response?.data?.message ?? fallback;
}

export function useAuth() {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const router = useRouter();

  const checkAuth = useCallback(async () => {
    const token = localStorage.getItem("token");
    if (!token) {
      setLoading(false);
      return;
    }

    try {
      const currentUser = await authService.getMe();
      setUser(currentUser);
    } catch {
      localStorage.removeItem("token");
      setUser(null);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    checkAuth();
  }, [checkAuth]);

  const login = useCallback(
    async (email: string, password: string) => {
      setError(null);
      try {
        const data = await authService.login(email, password);
        localStorage.setItem("token", data.token);
        setUser(data.user);
        router.push("/dashboard");
      } catch (err) {
        setError(toTurkishError(err, "Giris yapilamadi. Bilgilerinizi kontrol edin."));
      }
    },
    [router]
  );

  const register = useCallback(
    async (fullName: string, email: string, password: string) => {
      setError(null);
      try {
        await authService.register(fullName, email, password);
        router.push("/giris");
      } catch (err) {
        setError(toTurkishError(err, "Kayit olusturulamadi. Lutfen tekrar deneyin."));
      }
    },
    [router]
  );

  const logout = useCallback(() => {
    authService.logout();
    setUser(null);
    router.push("/giris");
  }, [router]);

  return useMemo(
    () => ({
      user,
      loading,
      error,
      isAuthenticated: Boolean(user),
      login,
      register,
      logout,
      setError,
      setUser,
    }),
    [error, loading, login, logout, register, user]
  );
}
