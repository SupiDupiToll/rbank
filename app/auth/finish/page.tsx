import type { Route } from "next";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { getCurrentAppUser } from "@/lib/current-user";
import { AUTH_REDIRECT_COOKIE_NAME, normalizeAuthRedirect } from "@/lib/auth-redirect";

type AuthFinishPageProps = {
  searchParams: Promise<{ retry?: string }>;
};

export default async function AuthFinishPage({ searchParams }: AuthFinishPageProps) {
  const { retry } = await searchParams;
  const isRetry = retry === "1";

  let user: Awaited<ReturnType<typeof getCurrentAppUser>> = null;
  try {
    user = await getCurrentAppUser();
  } catch (error) {
    // Direkt nach der Anmeldung kann die Datenbank kalt sein. Einmal neu
    // laden, bevor wir den Nutzer zurueck zur Anmeldung schicken.
    console.error(
      "[auth/finish] Benutzer konnte nicht geladen werden:",
      error instanceof Error ? error.message : error,
    );
  }

  const cookieStore = await cookies();
  const requestedRedirect = normalizeAuthRedirect(cookieStore.get(AUTH_REDIRECT_COOKIE_NAME)?.value);

  if (!user) {
    // Nach der Stack-Auth-Anmeldung sind die Sitzungscookies manchmal erst
    // beim naechsten Request sichtbar. Deshalb einmal ohne Fehler erneut laden.
    if (!isRetry) {
      redirect("/auth/finish?retry=1" as Route);
    }
    redirect("/handler/sign-in");
  }

  if (user.role === "ADMIN" && requestedRedirect !== "/auth/ios") {
    redirect("/admin");
  }

  redirect((requestedRedirect ?? "/dashboard") as Route);
}
