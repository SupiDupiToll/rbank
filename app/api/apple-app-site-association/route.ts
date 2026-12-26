import { NextResponse } from "next/server";

/** Bundle-ID der iOS-App, passend zu ios/RBank.xcodeproj. */
const IOS_BUNDLE_ID = "de.sdtoll.rbank";

/**
 * Apple App Site Association für Passkeys in der iOS-App.
 *
 * Die App lädt die Anmeldung in einem WKWebView. WebAuthn ist dort nur
 * erlaubt, wenn die Domain per Associated Domains freigegeben ist und diese
 * Datei die App-ID (Team-ID + Bundle-ID) enthält.
 */
export async function GET() {
  const teamId = (
    process.env.APPLE_WALLET_TEAM_IDENTIFIER ??
    process.env.APPLE_TEAM_ID ??
    ""
  ).trim();

  if (!/^[A-Z0-9]{10}$/.test(teamId)) {
    return NextResponse.json(
      { error: "Apple Team-ID ist auf dem Server nicht konfiguriert." },
      {
        status: 503,
        headers: { "Cache-Control": "no-store" },
      },
    );
  }

  return NextResponse.json(
    {
      webcredentials: {
        apps: [`${teamId}.${IOS_BUNDLE_ID}`],
      },
    },
    {
      headers: { "Cache-Control": "public, max-age=3600" },
    },
  );
}
