import { getCurrentAppUser } from "@/lib/current-user";
import { buildIosAuthCallbackUrl, createIosAuthHandoff } from "@/lib/ios-auth-handoff";

function redirectToApp(params: Record<string, string>) {
  return new Response(null, {
    status: 302,
    headers: {
      Location: buildIosAuthCallbackUrl(params),
      "Cache-Control": "no-store",
    },
  });
}

/**
 * Ziel nach der Anmeldung in der iOS-App (`/login?redirect=/auth/ios`).
 * Gibt einen Einmalcode an die App zurück, der die Sitzungscookies aus dem
 * Systembrowser enthält.
 */
export async function GET(request: Request) {
  try {
    const user = await getCurrentAppUser();

    if (!user) {
      return redirectToApp({ error: "unauthorized" });
    }

    if (user.role === "ADMIN") {
      return redirectToApp({ error: "admin" });
    }

    const code = await createIosAuthHandoff(request.headers.get("cookie"));

    if (!code) {
      return redirectToApp({ error: "failed" });
    }

    return redirectToApp({ code });
  } catch (error) {
    console.error(
      "[auth/ios] Anmeldung konnte nicht abgeschlossen werden:",
      error instanceof Error ? error.message : error,
    );
    return redirectToApp({ error: "failed" });
  }
}
