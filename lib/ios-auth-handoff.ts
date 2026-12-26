import { Redis } from "@upstash/redis";
import { env } from "@/lib/env";

/**
 * Einmaliger Handoff zwischen Systembrowser-Anmeldung und iOS-App.
 *
 * Die Anmeldung läuft in `ASWebAuthenticationSession` (Safari-Kontext), damit
 * Passkeys ohne Associated-Domains-Entitlement funktionieren. Die Cookies aus
 * diesem Browser können aber nicht von der App gelesen werden. Deshalb legt
 * `/auth/ios` die Cookies kurzzeitig unter einem Einmalcode ab und die App
 * tauscht den Code über `/api/ios/auth/exchange` gegen dieselben Cookies ein.
 */
export const IOS_AUTH_CALLBACK_SCHEME = "rbank";

const HANDOFF_KEY_PREFIX = "rbank:ios-auth-handoff:";
const HANDOFF_TTL_SECONDS = 180;
export const IOS_AUTH_CODE_PATTERN = /^[a-f0-9]{64}$/;
const COOKIE_NAME_PATTERN = /^[A-Za-z0-9!#$%&'*+\-.^_`|~]+$/;
const SKIPPED_COOKIE_NAMES = new Set(["rbank_auth_redirect"]);

export type IosAuthHandoff = {
  cookies: Array<{ name: string; value: string }>;
};

const upstashRedis =
  env.UPSTASH_REDIS_REST_URL && env.UPSTASH_REDIS_REST_TOKEN
    ? new Redis({
        url: env.UPSTASH_REDIS_REST_URL,
        token: env.UPSTASH_REDIS_REST_TOKEN,
      })
    : null;

const memoryStore = new Map<string, { handoff: IosAuthHandoff; expiresAt: number }>();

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
        COOKIE_NAME_PATTERN.test((cookie as { name: string }).name),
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

  const random = new Uint8Array(32);
  crypto.getRandomValues(random);
  const code = Array.from(random, (byte) => byte.toString(16).padStart(2, "0")).join("");
  const handoff: IosAuthHandoff = { cookies };

  if (upstashRedis) {
    await upstashRedis.set(`${HANDOFF_KEY_PREFIX}${code}`, JSON.stringify(handoff), {
      ex: HANDOFF_TTL_SECONDS,
    });
  } else {
    memoryStore.set(code, { handoff, expiresAt: Date.now() + HANDOFF_TTL_SECONDS * 1000 });
  }

  return code;
}

export async function consumeIosAuthHandoff(code: string): Promise<IosAuthHandoff | null> {
  if (!IOS_AUTH_CODE_PATTERN.test(code)) {
    return null;
  }

  if (upstashRedis) {
    const key = `${HANDOFF_KEY_PREFIX}${code}`;
    const raw = await upstashRedis.get(key);
    await upstashRedis.del(key);
    return normalizeHandoff(raw);
  }

  const now = Date.now();
  for (const [storedCode, entry] of memoryStore) {
    if (entry.expiresAt <= now) {
      memoryStore.delete(storedCode);
    }
  }

  const entry = memoryStore.get(code);
  memoryStore.delete(code);

  if (!entry || entry.expiresAt <= now) {
    return null;
  }

  return entry.handoff;
}
