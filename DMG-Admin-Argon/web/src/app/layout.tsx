import type { ReactNode } from "react";

import "./globals.css";

export const metadata = {
  title: "Skyfall Admin",
  description: "Skyfall Roblox Administration",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body style={{ margin: 0, fontFamily: "ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto" }}>
        {children}
      </body>
    </html>
  );
}
