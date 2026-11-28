import { createPrivateKey, createSign, type KeyObject } from "node:crypto";
import { walletConfig } from "@/lib/wallet/config";

let cachedApnsKey: KeyObject | null = null;

async function getApnsKey() {
  if (cachedApnsKey) {
    return cachedApnsKey;
  }

  if (walletConfig.apns.privateKeyBase64) {
    cachedApnsKey = createPrivateKey({
      key: Buffer.from(walletConfig.apns.privateKeyBase64, "base64"),
      format: "der",
      type: "pkcs8",
    });
  } else if (walletConfig.apns.privateKeyPath) {
    if (typeof process === "undefined" || !process.versions?.node) {
      throw new Error(
        `APNs: "${walletConfig.apns.privateKeyPath}" kann in dieser Laufzeit nicht gelesen werden. Setze stattdessen APPLE_APNS_PRIVATE_KEY.`,
      );
    }
    const { promises: fs } = await import("node:fs");
    const pem = await fs.readFile(walletConfig.apns.privateKeyPath, "utf8");
    cachedApnsKey = createPrivateKey(pem);
  } else {
    throw new Error("APNs-Push-Key ist nicht konfiguriert.");
  }

  return cachedApnsKey;
}

function base64UrlEncode(value: string) {
  return Buffer.from(value).toString("base64url");
}

async function createApnsJwt() {
  const header = base64UrlEncode(
    JSON.stringify({ alg: "ES256", kid: walletConfig.apns.keyId, typ: "JWT" }),
  );
  const now = Math.floor(Date.now() / 1000);
  const claims = base64UrlEncode(
    JSON.stringify({ iss: walletConfig.apns.teamId, iat: now }),
  );
  const signingInput = `${header}.${claims}`;
  const key = await getApnsKey();
  const signature = createSign("sha256")
    .update(signingInput)
    .sign({ key, dsaEncoding: "ieee-p1363" })
    .toString("base64url");
  return `${signingInput}.${signature}`;
}

function apnsHost() {
  return walletConfig.apns.environment === "development"
    ? "api.sandbox.push.apple.com"
    : "api.push.apple.com";
}

export function isApnsConfigured() {
  return walletConfig.apns.enabled && Boolean(walletConfig.apns.bundleId);
}

export async function sendPassPushUpdate(pushToken: string) {
  if (!isApnsConfigured()) {
    console.warn(
      "APNs-Push nicht konfiguriert – Wallet-Pass-Updates werden nicht gepusht. Fuer den Live-Betrieb APPLE_APNS_* Variablen setzen.",
    );
    return false;
  }

  const topic = walletConfig.apns.bundleId;
  if (!topic) {
    return false;
  }

  const token = await createApnsJwt();

  try {
    // Workers' fetch negotiates HTTP/2 with the APNs origin automatically.
    const response = await fetch(
      `https://${apnsHost()}/3/device/${pushToken}`,
      {
        method: "POST",
        headers: {
          "apns-topic": topic,
          "apns-push-type": "passkit-update",
          authorization: `bearer ${token}`,
        },
        body: "{}",
      },
    );

    if (response.ok) {
      return true;
    }

    console.error(`APNs-Antwort unerwartet: Status ${response.status}`);
    return false;
  } catch (error) {
    console.error(
      "APNs-Fehler:",
      error instanceof Error ? error.message : error,
    );
    return false;
  }
}
