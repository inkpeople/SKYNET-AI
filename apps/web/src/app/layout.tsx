import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "SKYNET AI — Agent Platform",
  description: "One command center for business and personal AI agents.",
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="ru">
      <body>{children}</body>
    </html>
  );
}
