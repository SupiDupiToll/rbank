import { prisma } from "@/lib/prisma";
import {
  hashSecret,
  isModernSecretHash,
  verifySecret,
} from "@/lib/secret-hash";
import { pinSchema } from "@/lib/security";

const MAX_PIN_ATTEMPTS = 5;
const PIN_LOCK_WINDOW_MS = 10 * 60_000;

export async function hashPin(pin: string) {
  const normalizedPin = pinSchema.parse(pin);
  return hashSecret(normalizedPin);
}

export async function verifyPin(pin: string, pinHash: string | null | undefined) {
  if (!pinHash) {
    return false;
  }

  const normalizedPin = pinSchema.parse(pin);
  return verifySecret(normalizedPin, pinHash);
}

/**
 * Aktualisiert einen alten bcrypt-/scrypt-PIN-Hash nach erfolgreicher Prüfung
 * auf das schnelle native PBKDF2-Format. Fehler blockieren den Aufruf nicht.
 */
export async function upgradeLegacyPinHash(
  userId: string,
  pin: string,
  pinHash: string | null | undefined,
) {
  if (!pinHash || isModernSecretHash(pinHash)) {
    return;
  }

  try {
    const normalizedPin = pinSchema.parse(pin);
    const nextHash = await hashSecret(normalizedPin);
    await prisma.user.updateMany({
      where: { id: userId, paymentPinHash: pinHash },
      data: { paymentPinHash: nextHash },
    });
  } catch (error) {
    console.error(
      "PIN-Hash konnte nicht aktualisiert werden:",
      error instanceof Error ? error.message : error,
    );
  }
}

export function getPinAttemptsRemaining(attemptCount: number) {
  return Math.max(0, MAX_PIN_ATTEMPTS - attemptCount);
}

export async function getRecentPinAttemptCount(userId: string, ip: string) {
  const windowStart = new Date(Date.now() - PIN_LOCK_WINDOW_MS);

  return prisma.pinAttempt.count({
    where: {
      userId,
      ip,
      createdAt: { gte: windowStart },
    },
  });
}

export async function recordFailedPinAttempt(userId: string, ip: string) {
  const createdAt = new Date();
  const windowStart = new Date(createdAt.getTime() - PIN_LOCK_WINDOW_MS);

  const result = await prisma.$transaction(async (tx) => {
    await tx.pinAttempt.create({
      data: { userId, ip, createdAt },
    });

    const recentAttempts = await tx.pinAttempt.count({
      where: {
        userId,
        ip,
        createdAt: { gte: windowStart },
      },
    });

    let lockedUntil: Date | null = null;

    if (recentAttempts >= MAX_PIN_ATTEMPTS) {
      lockedUntil = new Date(createdAt.getTime() + PIN_LOCK_WINDOW_MS);
      await tx.user.update({
        where: { id: userId },
        data: { pinLockedUntil: lockedUntil },
      });
    }

    return { recentAttempts, lockedUntil };
  });

  if (result.lockedUntil) {
    console.warn("Checkout PIN locked", { userId, ip, lockedUntil: result.lockedUntil.toISOString() });
  }

  return result;
}

export async function clearPinAttempts(userId: string, ip: string) {
  await prisma.$transaction([
    prisma.pinAttempt.deleteMany({ where: { userId, ip } }),
    prisma.user.update({
      where: { id: userId },
      data: { pinLockedUntil: null },
    }),
  ]);
}

export function getPinLockMessage(lockedUntil: Date) {
  const remainingMinutes = Math.max(
    1,
    Math.ceil((lockedUntil.getTime() - Date.now()) / 60_000),
  );
  return `PIN gesperrt. Bitte in ${remainingMinutes} Minute${remainingMinutes === 1 ? "" : "n"} erneut versuchen.`;
}

export const pinSecurity = {
  maxAttempts: MAX_PIN_ATTEMPTS,
  lockWindowMs: PIN_LOCK_WINDOW_MS,
};
