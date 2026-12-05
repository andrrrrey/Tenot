"use client";

import { useEffect, useCallback } from "react";
import { useRouter } from "next/navigation";
import { useStore } from "@/lib/store";
import { setAuthErrorHandler, clearAuthErrorHandler, ApiError } from "@/lib/api";
import { logout as logoutRequest, me } from "@/services/auth";

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const user = useStore((s) => s.user);
  const setUser = useStore((s) => s.setUser);
  const logout = useStore((s) => s.logout);
  const router = useRouter();

  /** Черный список (п. 2.14): выход из аккаунта и сообщение о блокировке на странице входа. */
  const handleBlocked = useCallback(
    (reason?: string | null) => {
      logout();
      void logoutRequest().catch(() => undefined);
      const qs = new URLSearchParams({ error: "blocked" });
      if (reason) qs.set("reason", reason);
      router.push(`/login?${qs.toString()}`);
    },
    [logout, router]
  );

  // Обработчик ошибок авторизации
  const handleAuthError = useCallback(
    (error: ApiError) => {
      if (error.errorCode === "ACCOUNT_BLOCKED") {
        handleBlocked(error.data?.reason);
      } else if (error.isUnauthorized) {
        // A 401 only means "session expired" when the application actually
        // had an authenticated user. Anonymous visitors may legitimately hit
        // optional protected endpoints and must remain on the public page.
        if (!user) return;
        logout();
        router.push("/login?error=session_expired");
      } else if (error.isForbidden) {
        // 403 - недостаточно прав
        router.push("/?error=forbidden");
      }
    },
    [user, logout, router, handleBlocked]
  );

  // Устанавливаем глобальный обработчик ошибок
  useEffect(() => {
    setAuthErrorHandler(handleAuthError);
    return () => clearAuthErrorHandler();
  }, [handleAuthError]);

  // Загружаем пользователя при старте
  useEffect(() => {
    // через общий me(): запрос склеивается с useMe() в карточках
    me()
      .then((data) => {
        if (data.blocked) {
          setUser(null);
          handleBlocked(data.blocked.reason);
        } else if (data.user) {
          setUser({
            id: String(data.user.id),
            name: data.user.name || data.user.email || "",
            role: data.user.role as "USER" | "ADMIN",
            avatarUrl: data.user.avatarUrl || null,
          });
        } else {
          setUser(null);
        }
      })
      .catch(() => {
        // Не авторизован - это нормально
      });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [setUser]);

  return <>{children}</>;
}
