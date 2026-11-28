"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { Button } from "@/components/ui/button";
import { Card } from "@/components/ui/card";
import { CSRF_HEADER_NAME, getCsrfTokenFromDocumentCookie } from "@/lib/csrf";
import { formatEuroFromCents } from "@/lib/money";
import { cn } from "@/lib/utils";

type CheckoutStatus =
  | "PENDING"
  | "COMPLETED"
  | "CANCELLED"
  | "EXPIRED"
  | "REFUNDED";

type CheckoutSummary = {
  status: CheckoutStatus;
  amount: number;
  currency: string;
  description: string;
  merchantName: string;
  donationBoxName: string | null;
  expiresAt: string;
};

const MIN_PIN_LENGTH = 4;
const MAX_PIN_LENGTH = 6;
const keypadDigits = ["1", "2", "3", "4", "5", "6", "7", "8", "9"];

const statusMessages: Record<Exclude<CheckoutStatus, "PENDING">, string> = {
  COMPLETED: "Dieser Checkout wurde bereits bezahlt.",
  CANCELLED: "Dieser Checkout wurde abgebrochen.",
  EXPIRED: "Dieser Checkout ist abgelaufen.",
  REFUNDED: "Dieser Checkout wurde bereits erstattet.",
};

/**
 * Zeigt einen gescannten Haendler-Checkout nativ im Popup an: Betrag und
 * Empfaenger kommen aus der Session, bezahlt wird mit PIN. Nach Erfolg wird
 * bewusst nicht zum Shop weitergeleitet.
 */
export function CheckoutPaymentPopup({
  token,
  onClose,
}: {
  token: string;
  onClose: () => void;
}) {
  const router = useRouter();
  const [session, setSession] = useState<CheckoutSummary | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [loadError, setLoadError] = useState("");
  const [pin, setPin] = useState("");
  const [message, setMessage] = useState("");
  const [remainingAttempts, setRemainingAttempts] = useState<number | null>(
    null,
  );
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [success, setSuccess] = useState<{
    transactionId: string | null;
  } | null>(null);

  useEffect(() => {
    const controller = new AbortController();

    async function loadSession() {
      setIsLoading(true);
      setLoadError("");

      try {
        const response = await fetch(
          `/api/customer/checkout/${encodeURIComponent(token)}`,
          { signal: controller.signal },
        );
        const data = (await response.json()) as CheckoutSummary & {
          error?: string;
        };

        if (!response.ok) {
          setLoadError(data.error ?? "Checkout konnte nicht geladen werden.");
          return;
        }

        setSession(data);
      } catch {
        if (controller.signal.aborted) return;
        setLoadError("Checkout konnte nicht geladen werden.");
      } finally {
        if (!controller.signal.aborted) setIsLoading(false);
      }
    }

    void loadSession();

    return () => controller.abort();
  }, [token]);

  function handleDigitInput(digit: string) {
    setMessage("");
    setPin((currentPin) =>
      currentPin.length >= MAX_PIN_LENGTH ? currentPin : `${currentPin}${digit}`,
    );
  }

  function handleBackspace() {
    setMessage("");
    setPin((currentPin) => currentPin.slice(0, -1));
  }

  async function handleConfirm() {
    if (pin.length < MIN_PIN_LENGTH) {
      setMessage("Bitte die PIN eingeben (4 bis 6 Ziffern).");
      return;
    }

    setIsSubmitting(true);
    setMessage("");
    setRemainingAttempts(null);

    try {
      const response = await fetch(
        `/api/pay/checkout/${encodeURIComponent(token)}/confirm`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "x-rbank-native-checkout": "1",
            [CSRF_HEADER_NAME]: getCsrfTokenFromDocumentCookie(),
          },
          body: JSON.stringify({ pin }),
        },
      );

      const data = (await response.json()) as {
        error?: string;
        remainingAttempts?: number;
        transactionId?: string;
      };

      if (!response.ok) {
        setMessage(data.error ?? "Zahlung konnte nicht ausgefuehrt werden.");
        setRemainingAttempts(data.remainingAttempts ?? null);
        return;
      }

      setPin("");
      setSuccess({ transactionId: data.transactionId ?? null });
      router.refresh();
    } catch {
      setMessage("Zahlung konnte nicht ausgefuehrt werden.");
    } finally {
      setIsSubmitting(false);
    }
  }

  function handleClose() {
    if (success) {
      router.refresh();
    }
    onClose();
  }

  if (isLoading) {
    return (
      <Card className="flex flex-col items-center justify-center gap-3 py-12 text-center">
        <span className="h-8 w-8 animate-spin rounded-full border-2 border-on-surface-variant border-t-primary" />
        <p className="text-sm text-on-surface-variant">
          Checkout wird geladen…
        </p>
      </Card>
    );
  }

  if (loadError || !session) {
    return (
      <Card className="space-y-6">
        <div>
          <p className="font-label-sm text-label-sm text-primary">Checkout</p>
          <h1 className="font-headline-md text-headline-md mt-3 text-on-surface">
            Nicht verfügbar
          </h1>
        </div>
        <p className="text-sm text-on-surface-variant">
          {loadError || "Checkout konnte nicht geladen werden."}
        </p>
        <Button className="h-14 w-full" onClick={handleClose} type="button">
          Schließen
        </Button>
      </Card>
    );
  }

  const payeeName = session.donationBoxName ?? session.merchantName;

  if (success) {
    return (
      <Card className="space-y-6">
        <div>
          <p className="font-label-sm text-label-sm text-primary">Abschluss</p>
          <h1 className="font-headline-md text-headline-md mt-3 text-on-surface">
            Zahlung erfolgreich
          </h1>
        </div>
        <div className="glass-card mesh-gradient flex h-16 w-16 items-center justify-center">
          <span className="material-symbols-outlined text-3xl text-primary">
            check_circle
          </span>
        </div>
        <p className="text-on-surface-variant">
          {formatEuroFromCents(session.amount)} wurde an {payeeName}{" "}
          überwiesen.
        </p>
        {success.transactionId ? (
          <p className="font-label-sm text-label-sm text-on-surface-variant/70">
            Transaktion {success.transactionId}
          </p>
        ) : null}
        <Button className="h-14 w-full" onClick={handleClose} type="button">
          Fertig
        </Button>
      </Card>
    );
  }

  if (session.status !== "PENDING") {
    return (
      <Card className="space-y-6">
        <div>
          <p className="font-label-sm text-label-sm text-primary">Checkout</p>
          <h1 className="font-headline-md text-headline-md mt-3 text-on-surface">
            Nicht mehr verfügbar
          </h1>
        </div>
        <p className="text-sm text-on-surface-variant">
          {statusMessages[session.status]}
        </p>
        <Button className="h-14 w-full" onClick={handleClose} type="button">
          Schließen
        </Button>
      </Card>
    );
  }

  const pinSlotCount = Math.min(
    MAX_PIN_LENGTH,
    Math.max(MIN_PIN_LENGTH, pin.length),
  );
  const pinGridClass =
    pinSlotCount === 6
      ? "grid-cols-6"
      : pinSlotCount === 5
        ? "grid-cols-5"
        : "grid-cols-4";

  return (
    <Card className="space-y-6">
      <div>
        <p className="font-label-sm text-label-sm text-primary">
          {session.donationBoxName ? "Spendenbox" : "RBank Pay"}
        </p>
        <h1 className="font-headline-md text-headline-md mt-3 text-on-surface">
          {session.donationBoxName
            ? `Spende an ${payeeName}`
            : `Bezahlung an ${session.merchantName}`}
        </h1>
        <p className="mt-2 text-sm text-on-surface-variant">
          {session.description}
        </p>
      </div>

      <div className="glass-card mesh-gradient rounded-xl p-5">
        <p className="text-sm text-on-surface-variant">Betrag</p>
        <p className="font-balance-display text-balance-display mt-2 text-primary">
          {formatEuroFromCents(session.amount)}
        </p>
        <p className="mt-4 text-sm text-on-surface-variant">Empfänger</p>
        <p className="mt-1 font-semibold text-on-surface">{payeeName}</p>
      </div>

      <div className="space-y-3">
        <p className="font-label-sm text-label-sm text-on-surface">
          PIN des zahlenden Nutzers
        </p>
        <div className={cn("grid gap-3", pinGridClass)}>
          {Array.from({ length: pinSlotCount }, (_, index) => (
            <div
              key={index}
              aria-hidden="true"
              className={cn(
                "flex h-16 items-center justify-center rounded-2xl border text-3xl",
                index < pin.length
                  ? "border-primary/40 bg-primary-container/20 text-primary"
                  : "border-white/10 bg-surface-container-high/70 text-on-surface-variant",
              )}
            >
              {index < pin.length ? "*" : ""}
            </div>
          ))}
        </div>
      </div>

      <div className="grid grid-cols-3 gap-3">
        {keypadDigits.map((digit) => (
          <Button
            key={digit}
            className="h-16 rounded-2xl text-2xl"
            disabled={isSubmitting}
            onClick={() => handleDigitInput(digit)}
            type="button"
            variant="outline"
          >
            {digit}
          </Button>
        ))}
        <Button
          className="h-16 rounded-2xl text-lg"
          disabled={isSubmitting}
          onClick={handleBackspace}
          type="button"
          variant="outline"
        >
          Löschen
        </Button>
        <Button
          className="h-16 rounded-2xl text-2xl"
          disabled={isSubmitting}
          onClick={() => handleDigitInput("0")}
          type="button"
          variant="outline"
        >
          0
        </Button>
        <Button
          className="h-16 rounded-2xl"
          disabled={isSubmitting || pin.length < MIN_PIN_LENGTH}
          onClick={handleConfirm}
          type="button"
        >
          OK
        </Button>
      </div>

      {remainingAttempts !== null ? (
        <p className="text-sm text-error">
          Noch {remainingAttempts} Versuche
        </p>
      ) : null}

      {message ? <p className="text-sm text-error">{message}</p> : null}

      <div className="flex flex-col gap-3">
        <Button
          className="w-full"
          disabled={isSubmitting || pin.length < MIN_PIN_LENGTH}
          onClick={handleConfirm}
          type="button"
        >
          {isSubmitting ? "Zahlung wird geprueft..." : "Zahlung bestaetigen"}
        </Button>
        <Button
          className="w-full"
          disabled={isSubmitting}
          onClick={handleClose}
          type="button"
          variant="outline"
        >
          Abbrechen
        </Button>
      </div>

      <p className="text-center text-xs text-on-surface-variant">
        Die Zahlung wird direkt in RBank abgeschlossen – ohne Weiterleitung zum
        Shop.
      </p>
    </Card>
  );
}
