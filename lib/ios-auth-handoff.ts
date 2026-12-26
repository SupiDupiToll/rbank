import { env } from "@/lib/env";

/**
 * Einmaliger Handoff zwischen Systembrowser-Anmeldung und iOS-App.
 *
 * Die Anmeldung läuft in `ASWebAuthenticationSession` (Safari-Kontext), damit
 * Passkeys ohne Associated-Domains-Entitlement funktionieren. Die Cookies aus
 * diesem Browser können aber nicht von der App gelesen werden. Deshalb legt
 * `/auth/ios` die Cookies kurzzeitig in einem verschlüsselten Einmalcode ab
 * und die App tauscht den Code über `/api/ios/auth/exchange` gegen dieselben
 * Cookies ein.
 *
 * Der Code ist zustandslos: Die Cookies werden mit AES-256-GCM verschlüsselt
 * und mit Ablaufzeit in den Code gelegt. So braucht der Server keinen
 * gemeinsamen Speicher (Redis/In-Memory), der bei Cloudflare Workers über
 * verschiedene Instanzen verteilt sein kann.
 */
export const IOS_AUTH_CALLBACK_SCHEME = "rbank";

const HANDOFF_TTL_MS = 180_000;
export const IOS_AUTH_CODE_PATTERN =
  /^[A-Za-z0-9_-]{8,64}\.[A-Za-z0-9_-]{16,16384}$/;
const COOKIE_NAME_PATTERN = /^[A-Za-z0-9!#$%&'*+\-.^_`|~]+$/;
const SKIPPED_COOKIE_NAMES = new Set(["rbank_auth_redirect"]);

export type IosAuthHandoff = {
  cookies: Array<{ name: string; value: string }>;
};

const encoder = new TextEncoder();
const decoder = new TextDecoder();

function toBase64Url(bytes: Uint8Array) {
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function fromBase64Url(value: string) {
  const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, "=");
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let index = 0; index < binary.length; index += 1) {
    bytes[index] = binary.charCodeAt(index);
  }
  return bytes;
}

let handoffKey: Promise<CryptoKey> | null = null;

function getHandoffKey(): Promise<CryptoKey> {
  if (!handoffKey) {
    handoffKey = (async () => {
      const material = encoder.encode(
        `rbank-ios-auth-handoff:${env.STACK_SECRET_SERVER_KEY}`,
      );
      const digest = await crypto.subtle.digest("SHA-256", material);
      return crypto.subtle.importKey("raw", digest, "AES-GCM", false, [
        "encrypt",
        "decrypt",
      ]);
    })();
  }
  return handoffKey;
}

function parseCookieHeader(header: string | null | undefined) {
  const cookies: Array<{ name: string; value: string }> = [];

  if (!header) {
    return cookies;
  }

  for (const part of header.split(";")) {
    const separator = part.indexOf("=");
    if (separator <= 0) continue;

    const name = part.slice(0, separator).trim();
    const value = part.slice(separator + 1).trim();
    if (!COOKIE_NAME_PATTERN.test(name) || SKIPPED_COOKIE_NAMES.has(name)) continue;

    cookies.push({ name, value });
  }

  return cookies;
}

function normalizeHandoff(value: unknown): IosAuthHandoff | null {
  if (typeof value === "string") {
    try {
      return normalizeHandoff(JSON.parse(value));
    } catch {
      return null;
    }
  }

  if (value && typeof value === "object" && Array.isArray((value as { cookies?: unknown }).cookies)) {
    const cookies = (value as { cookies: unknown[] }).cookies.filter(
      (cookie): cookie is { name: string; value: string } =>
        Boolean(cookie) &&
        typeof cookie === "object" &&
        typeof (cookie as { name?: unknown }).name === "string" &&
        typeof (cookie as { value?: unknown }).value === "string" &&
        COOKIE_NAME_PATTERN.test((cookie as { name: string }).name) &&
        !SKIPPED_COOKIE_NAMES.has((cookie as { name: string }).name) &&
        typeof (cookie as { value: string }).value === "string",
    );

    return cookies.length > 0 ? { cookies } : null;
  }

  return null;
}

export function buildIosAuthCallbackUrl(params: Record<string, string>) {
  return `${IOS_AUTH_CALLBACK_SCHEME}://auth/callback?${new URLSearchParams(params).toString()}`;
}

export async function createIosAuthHandoff(cookieHeader: string | null | undefined): Promise<string | null> {
  const cookies = parseCookieHeader(cookieHeader);
  if (cookies.length === 0) {
    return null;
  }

  const key = await getHandoffKey();
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const payload = JSON.stringify({
    cookies,
    exp: Date.now() + HANDOFF_TTL_MS,
  });
  const ciphertext = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv },
    key,
    encoder.encode(payload),
  );

  return `${toBase64Url(iv)}.${toBase64Url(new Uint8Array(ciphertext))}`;
}

export async function consumeIosAuthHandoff(code: string): Promise<IosAuthHandoff | null> {
  if (!IOS_AUTH_CODE_PATTERN.test(code)) {
    return null;
  }

  const [ivPart, dataPart] = code.split(".");
  if (!ivPart || !dataPart) {
    return null;
  }

  try {
    const key = await getHandoffKey();
    const iv = fromBase64Url(ivPart);
    const data = fromBase64Url(dataPart);
    if (iv.length !== 12 || data.length === 0) {
      return null;
    }

    const plaintext = await crypto.subtle.decrypt({ name: "AES-GCM", iv }, key, data);
    const parsed = JSON.parse(decoder.decode(plaintext)) as unknown;
    if (!parsed || typeof parsed !== "object") {
      return null;
    }

    const exp = (parsed as { exp?: unknown }).exp;
    if (typeof exp !== "number" || !Number.isFinite(exp) || exp < Date.now()) {
      return null;
    }

    return normalizeHandoff(parsed);
  } catch {
    return null;
  }
}
