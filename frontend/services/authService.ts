import api from "@/lib/axios";
import type { ApiResponse, User } from "@/types";

interface AuthData {
  token: string;
  user: User;
}

export const authService = {
  async login(email: string, password: string) {
    const response = await api.post<ApiResponse<AuthData>>("/api/auth/login", {
      email,
      password,
    });
    return response.data.data;
  },

  async register(fullName: string, email: string, password: string) {
    const response = await api.post<ApiResponse<AuthData>>("/api/auth/register", {
      fullName,
      email,
      password,
    });
    return response.data.data;
  },

  async getMe() {
    const response = await api.get<ApiResponse<User>>("/api/auth/me");
    return response.data.data;
  },

  logout() {
    if (typeof window !== "undefined") {
      localStorage.removeItem("token");
    }
  },
};
