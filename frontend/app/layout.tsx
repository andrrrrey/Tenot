import "./globals.css";
import type { Metadata } from "next";
import { I18nProvider } from "@/i18n/I18nProvider";
import { getServerLocale } from "@/i18n/server";
import { translate } from "@/i18n/translate";
import { SiteHeader } from "@/components/SiteHeader";
import { SiteFooter } from "@/components/SiteFooter";
import { AuthProvider } from "@/components/AuthProvider";
import { CaptchaProvider } from "@/components/CaptchaProvider";
import ChatWidget from "@/components/ChatWidget";
import { MobileBottomNav } from "@/components/MobileBottomNav";
import { MainContent } from "@/components/MainContent";

export async function generateMetadata(): Promise<Metadata> {
  const locale = await getServerLocale();
  return {
    title: translate(locale, "meta.title"),
    description: translate(locale, "meta.description"),
  };
}

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const locale = await getServerLocale();
  return (
    <html lang={locale}>
      <head>
        <meta name="viewport" content="width=device-width, initial-scale=1" />
      </head>
      <body>
        <I18nProvider initialLocale={locale}>
        <AuthProvider>
          <div style={{ display: "flex", flexDirection: "column", minHeight: "100vh" }}>
            <SiteHeader />
            <MainContent>{children}</MainContent>
            <SiteFooter />
          </div>
          <ChatWidget />
          <MobileBottomNav />
          <CaptchaProvider />
        </AuthProvider>
        </I18nProvider>
      </body>
    </html>
  );
}
