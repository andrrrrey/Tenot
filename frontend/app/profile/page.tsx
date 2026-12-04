"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { useT } from "@/i18n/I18nProvider";

/**
 * Страница /profile редиректит на единый личный кабинет /me
 * Все функции профиля теперь доступны через /me
 */
export default function ProfileRedirect() {
  const router = useRouter();
  const { t } = useT();

  useEffect(() => {
    router.replace("/me");
  }, [router]);

  return (
    <div className="card">
      {t("profile.redirect")}
    </div>
  );
}
