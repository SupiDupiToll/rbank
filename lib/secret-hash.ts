import { scrypt as scryptCallback, timingSafeEqual } from "node:crypto";
import { promisify } from "node:util";

const scrypt = promisify(scryptCallback);

const PBKDF2_PREFIX = "pbkdf2-sha256";
const PBKDF2_ITERATIONS = 100_000;
const PBKDF2_MAX_ITERATIONS = 1_000_000;
const SALT_BYTES = 16;
const KEY_BYTES = 32;

function toHex(bytes: Uint8Array) {
  let hex = "";
  for (const byte of bytes) {
    hex += byte.toString(16).padStart(2, "0");
  }
  return hex;
}

function fromHex(hex: string): Uint8Array<ArrayBuffer> {
  const normalized = hex.length % 2 === 0 ? hex : `0${hex}`;
  const bytes = new Uint8Array(normalized.length / 2);
  for (let index = 0; index < bytes.length; index += 1) {
    const value = Number.parseInt(normalized.slice(index * 2, index * 2 + 2), 16);
    if (Number.isNaN(value)) {
      return new Uint8Array(0);
    }
    bytes[index] = value;
  }
  return bytes;
}

async function derivePbkdf2(
  secret: string,
  salt: Uint8Array<ArrayBuffer>,
  iterations: number,
  bytes: number,
) {
  const key = await globalThis.crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    "PBKDF2",
    false,
    ["deriveBits"],
  );
  const derived = await globalThis.crypto.subtle.deriveBits(
    {
      name: "PBKDF2",
      hash: "SHA-256",
      salt,
      iterations,
    },
    key,
    bytes * 8,
  );
  return new Uint8Array(derived);
}

/**
 * Erzeugt einen neuen Hash im nativen PBKDF2-Format.
 *
 * PBKDF2 läuft über WebCrypto (in Workers nativ/BoringSSL) und braucht nur
 * einen Bruchteil der CPU-Zeit von purem JavaScript wie bcryptjs.
 */
export async function hashSecret(secret: string) {
  const salt = globalThis.crypto.getRandomValues(new Uint8Array(SALT_BYTES));
  const derived = await derivePbkdf2(secret, salt, PBKDF2_ITERATIONS, KEY_BYTES);
  return `${PBKDF2_PREFIX}$${PBKDF2_ITERATIONS}$${toHex(salt)}$${toHex(derived)}`;
}

export function isModernSecretHash(hash: string | null | undefined) {
  return Boolean(hash && hash.startsWith(`${PBKDF2_PREFIX}$`));
}

async function verifyPbkdf2Secret(secret: string, storedHash: string) {
  const [prefix, iterationsRaw, saltHex, hashHex] = storedHash.split("$");
  const iterations = Number(iterationsRaw);

  if (
    prefix !== PBKDF2_PREFIX ||
    !saltHex ||
    !hashHex ||
    !Number.isInteger(iterations) ||
    iterations <= 0 ||
    iterations > PBKDF2_MAX_ITERATIONS
  ) {
    return false;
  }

  const salt = fromHex(saltHex);
  const expected = fromHex(hashHex);
  if (salt.length === 0 || expected.length === 0) {
    return false;
  }

  const derived = await derivePbkdf2(secret, salt, iterations, expected.length);
  return timingSafeEqual(derived, expected);
}

async function verifyLegacyScryptSecret(secret: string, storedHash: string) {
  const [salt, hashHex] = storedHash.split(":");

  if (!salt || !hashHex) {
    return false;
  }

  const expected = fromHex(hashHex);
  if (expected.length === 0) {
    return false;
  }

  const derived = (await scrypt(secret, salt, expected.length)) as Buffer;
  const derivedBytes = new Uint8Array(
    derived.buffer,
    derived.byteOffset,
    derived.byteLength,
  );
  return derivedBytes.length === expected.length && timingSafeEqual(derivedBytes, expected);
}

async function verifyLegacyBcryptSecret(secret: string, storedHash: string) {
  // bcryptjs wird nur noch für bestehende Alt-Hashes geladen. Nach der ersten
  // erfolgreichen Prüfung wird der Hash auf PBKDF2 aktualisiert.
  const { compare } = await import("bcryptjs");
  try {
    return await compare(secret, storedHash);
  } catch {
    return false;
  }
}

export async function verifySecret(secret: string, storedHash: string | null | undefined) {
  if (!storedHash) {
    return false;
  }

  if (storedHash.startsWith(`${PBKDF2_PREFIX}$`)) {
    return verifyPbkdf2Secret(secret, storedHash);
  }

  if (storedHash.startsWith("$2")) {
    return verifyLegacyBcryptSecret(secret, storedHash);
  }

  if (storedHash.includes(":")) {
    return verifyLegacyScryptSecret(secret, storedHash);
  }

  return false;
}
