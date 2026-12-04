import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "CIVIC SENSE | Authority Console", description: "Civic issue triage and resolution dashboard" };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="en"><body>{children}</body></html>; }
