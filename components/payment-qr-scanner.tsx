"use client";

import { useEffect, useRef, useState } from "react";
import { Html5Qrcode } from "html5-qrcode";
import QRCode from "qrcode";
import { Button } from "@/components/ui/button";
import { CheckoutPaymentPopup } from "@/components/checkout-payment-popup";
import { PaymentRequestFlow } from "@/components/payment-request-flow";
import { cn } from "@/lib/utils";

const RBANK_PAY_PREFIX = "RBANK:PAY:";
const RBANK_CHECKOUT_PREFIX = "RBANK:CHECKOUT:";
const CUSTOMER_ID_PATTERN = /^c[a-z0-9]{24,}$/i;
const PAYMENT_TOKEN_PATTERN = /^pay_[a-f0-9]{24,}$/i;

type ScannedTarget =
  | { kind: "recipient"; userId: string; displayName: string }
  | { kind: "checkout"; token: string };

function parseRbankPayload(rawValue: string): ScannedTarget | null {
  const trimmedValue = rawValue.trim();

  if (trimmedValue.startsWith(RBANK_PAY_PREFIX)) {
    const recipientUserId = trimmedValue.slice(RBANK_PAY_PREFIX.length).trim();
    return CUSTOMER_ID_PATTERN.test(recipientUserId)
      ? { kind: "recipient", userId: recipientUserId, displayName: "Empfänger" }
      : null;
  }

  if (trimmedValue.startsWith(RBANK_CHECKOUT_PREFIX)) {
    const token = trimmedValue.slice(RBANK_CHECKOUT_PREFIX.length).trim();
    return PAYMENT_TOKEN_PATTERN.test(token)
      ? { kind: "checkout", token }
      : null;
  }

  // QR-Code enthält nur den Payment-Token (z.B. aus einem Händler-Terminal).
  if (PAYMENT_TOKEN_PATTERN.test(trimmedValue)) {
    return { kind: "checkout", token: trimmedValue };
  }

  // URLs von RBank: alte Zahlungslinks (/zahlungen/<userId>) sowie
  // Händler-Checkouts (/pay/<token> und /embed/pay/<token>).
  try {
    const normalizedUrl =
      trimmedValue.startsWith("http://") || trimmedValue.startsWith("https://")
        ? trimmedValue
        : `https://${trimmedValue}`;
    const parsedUrl = new URL(normalizedUrl);

    if (parsedUrl.hostname !== window.location.hostname) {
      return null;
    }

    const segments = parsedUrl.pathname.split("/").filter(Boolean);

    if (segments[0] === "pay" && segments.length === 2) {
      const token = segments[1];
      return PAYMENT_TOKEN_PATTERN.test(token)
        ? { kind: "checkout", token }
        : null;
    }

    if (
      segments[0] === "embed" &&
      segments[1] === "pay" &&
      segments.length === 3
    ) {
      const token = segments[2];
      return PAYMENT_TOKEN_PATTERN.test(token)
        ? { kind: "checkout", token }
        : null;
    }

    if (segments[0] === "zahlungen") {
      const userId = segments[1] ?? "";
      return CUSTOMER_ID_PATTERN.test(userId)
        ? { kind: "recipient", userId, displayName: "Empfänger" }
        : null;
    }
  } catch {
    // Kein URL-Format – ignorieren.
  }

  return null;
}

export function PaymentQrScanner({ myUserId }: { myUserId: string }) {
  const scannerRef = useRef<Html5Qrcode | null>(null);
  const isHandledRef = useRef(false);
  const isMountedRef = useRef(false);
  /** Zählt Start-/Stoppvorgänge, damit ein spät auflösender Start erkannt wird. */
  const scannerSessionRef = useRef(0);
  const startPromiseRef = useRef<Promise<void> | null>(null);
  const [isStarting, setIsStarting] = useState(false);
  const [isScanning, setIsScanning] = useState(false);
  const [message, setMessage] = useState("Kamera wird geöffnet…");
  const [qrDataUrl, setQrDataUrl] = useState<string | null>(null);
  const [scannedTarget, setScannedTarget] = useState<ScannedTarget | null>(null);

  useEffect(() => {
    let cancelled = false;

    QRCode.toDataURL(`${RBANK_PAY_PREFIX}${myUserId}`, {
      margin: 2,
      width: 256,
      color: { dark: "#1e3a5f", light: "#ffffff" },
    })
      .then((url) => {
        if (!cancelled) setQrDataUrl(url);
      })
      .catch(() => {
        // QR-Code konnte nicht generiert werden – Hinweis reicht.
      });

    return () => {
      cancelled = true;
    };
  }, [myUserId]);

  useEffect(() => {
    isMountedRef.current = true;
    void startScanner();

    return () => {
      isMountedRef.current = false;
      // Kamera auch dann sauber beenden, wenn der Nutzer den Scanner nicht
      // selbst gestoppt hat. Wichtig: stop() ist asynchron, clear() darf erst
      // danach laufen – sonst wirft html5-qrcode
      // "Cannot clear while scan is ongoing".
      void stopScanner();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  async function startScanner() {
    // Läuft gerade ein Start (z.B. StrictMode-Remount), erst dessen Ende
    // abwarten – sonst würden zwei Scanner auf dasselbe Element zugreifen.
    if (startPromiseRef.current) {
      await startPromiseRef.current;
    }

    if (scannerRef.current || !isMountedRef.current) return;

    const session = scannerSessionRef.current + 1;
    scannerSessionRef.current = session;

    setIsStarting(true);
    setMessage("Kamerazugriff wird angefragt…");

    const scanner = new Html5Qrcode("qr-reader");
    scannerRef.current = scanner;

    const startPromise = (async () => {
      try {
        await scanner.start(
          { facingMode: "environment" },
          {
            fps: 10,
            qrbox: { width: 250, height: 250 },
          },
          (decodedText) => {
            if (isHandledRef.current) return;

            const target = parseRbankPayload(decodedText);

            if (target?.kind === "checkout") {
              isHandledRef.current = true;
              setMessage("RBank-Checkout erkannt. Zahlung wird geöffnet…");
              void openCheckoutPopup(target.token);
            } else if (target?.kind === "recipient") {
              isHandledRef.current = true;
              setMessage("RBank-Code erkannt. Zahlung wird geöffnet…");
              void openPaymentPopup(target.userId);
            } else {
              setMessage("Kein gültiger RBank-Code erkannt.");
            }
          },
          () => {
            // Scan error – silently ignore
          },
        );
      } catch {
        if (scannerRef.current === scanner) scannerRef.current = null;
        await releaseScanner(scanner);
        if (isMountedRef.current && scannerSessionRef.current === session) {
          setIsStarting(false);
          setMessage("Kamerazugriff verweigert oder nicht verfügbar.");
        }
        return;
      }

      // Während des Starts gestoppt oder Komponente verlassen: Kamera direkt
      // wieder freigeben, statt sie im Hintergrund weiterlaufen zu lassen.
      if (scannerSessionRef.current !== session || !isMountedRef.current) {
        await releaseScanner(scanner);
        if (isMountedRef.current) setIsStarting(false);
        return;
      }

      setIsScanning(true);
      setIsStarting(false);
      setMessage("QR-Code wird gesucht…");
    })();

    startPromiseRef.current = startPromise;

    try {
      await startPromise;
    } finally {
      if (startPromiseRef.current === startPromise) {
        startPromiseRef.current = null;
      }
    }
  }

  async function stopScanner() {
    // Laufenden Start entwerten, damit er sich nach dem Auflösen selbst beendet.
    scannerSessionRef.current += 1;

    const scanner = scannerRef.current;
    scannerRef.current = null;

    if (isMountedRef.current) {
      setIsScanning(false);
      setIsStarting(false);
    }

    if (!scanner) return;
    await releaseScanner(scanner);
  }

  /** Stoppt einen Scanner und räumt ihn auf – ohne unhandled rejections. */
  async function releaseScanner(scanner: Html5Qrcode) {
    try {
      // stop() wirft synchron, wenn der Scanner (noch) nicht läuft.
      await scanner.stop();
    } catch {
      // Scanner war bereits gestoppt / noch nicht bereit.
    }

    try {
      scanner.clear();
    } catch {
      // clear() wirft, solange die Kamera noch läuft – dann läuft der
      // Stream bereits aus und der Aufruf ist nicht mehr nötig.
    }
  }

  async function openPaymentPopup(recipientUserId: string) {
    await stopScanner();

    // Popup sofort öffnen – der Name wird im Hintergrund nachgeladen.
    setScannedTarget({
      kind: "recipient",
      userId: recipientUserId,
      displayName: "Empfänger",
    });

    try {
      const response = await fetch(
        `/api/customer/recipient/${recipientUserId}`,
      );
      if (!response.ok) return;
      const data = (await response.json()) as { displayName?: string };
      if (!data.displayName) return;
      const displayName = data.displayName;
      setScannedTarget((current) =>
        current?.kind === "recipient" && current.userId === recipientUserId
          ? { ...current, displayName }
          : current,
      );
    } catch {
      // Name bleibt Platzhalter – die Zahlung prüft den Empfänger serverseitig.
    }
  }

  async function openCheckoutPopup(token: string) {
    await stopScanner();
    setScannedTarget({ kind: "checkout", token });
  }

  function closePaymentPopup() {
    setScannedTarget(null);
    isHandledRef.current = false;
    setMessage("QR-Code wird gesucht…");
    void startScanner();
  }

  return (
    <div className="space-y-6">
      {/* Scanner Area */}
      <div className="glass-card relative overflow-hidden rounded-2xl">
        <div id="qr-reader" className="aspect-[4/5] md:aspect-[16/9]" />

        {!isScanning ? (
          <div className="absolute inset-0 flex flex-col items-center justify-center gap-3 bg-surface/95 p-6 text-center backdrop-blur-sm">
            {isStarting ? (
              <>
                <span className="h-8 w-8 animate-spin rounded-full border-2 border-on-surface-variant border-t-primary" />
                <p className="text-sm text-on-surface-variant">
                  Kamerazugriff wird angefragt…
                </p>
              </>
            ) : (
              <>
                <span className="material-symbols-outlined text-4xl text-primary">
                  qr_code_scanner
                </span>
                <p className="text-sm text-on-surface-variant">
                  Kamera nicht aktiv
                </p>
                <Button
                  className="h-12 px-6"
                  onClick={startScanner}
                  type="button"
                >
                  Kamera starten
                </Button>
              </>
            )}
          </div>
        ) : (
          <button
            type="button"
            onClick={() => {
              void stopScanner();
              setMessage("Scanner gestoppt.");
            }}
            className="absolute right-3 top-3 flex items-center gap-1 rounded-full bg-black/50 px-3 py-1.5 text-xs font-semibold text-white backdrop-blur-sm transition-colors hover:bg-black/70"
          >
            <span className="material-symbols-outlined text-sm">stop</span>
            Stoppen
          </button>
        )}
      </div>

      {/* Status */}
      <div className="glass-card rounded-2xl p-4">
        <p className="font-label-sm text-label-sm text-primary">Status</p>
        <p className="mt-1 text-sm text-on-surface">{message}</p>
      </div>

      {/* Händler QR-Code */}
      <div className="glass-card rounded-2xl p-5">
        <div className="flex items-center gap-2">
          <span className="material-symbols-outlined text-lg text-primary">
            storefront
          </span>
          <p className="font-label-sm text-label-sm text-primary">
            Händler QR-Code
          </p>
        </div>
        <p className="mt-2 text-sm text-on-surface-variant">
          Kunden können diesen Code in ihrer RBank-App scannen, um dir einen
          Betrag zu zahlen. Kein Link nötig – nur RBank versteht ihn.
        </p>
        <div
          className={cn(
            "mt-4 flex items-center justify-center rounded-2xl bg-white p-4",
            !qrDataUrl && "min-h-40",
          )}
        >
          {qrDataUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={qrDataUrl}
              alt="Händler QR-Code für RBank-Zahlungen"
              className="h-48 w-48"
            />
          ) : (
            <p className="text-sm text-on-surface-variant">
              QR-Code wird generiert…
            </p>
          )}
        </div>
      </div>

      {/* So geht's */}
      <div className="glass-card rounded-2xl p-4">
        <p className="font-label-sm text-label-sm mb-3 text-on-surface-variant">
          So geht&apos;s
        </p>
        <ol className="space-y-2 text-sm text-on-surface-variant">
          <li className="flex gap-3">
            <span className="glass-card flex h-6 w-6 shrink-0 items-center justify-center rounded-full text-xs font-bold text-on-surface">
              1
            </span>
            RBank-Zahlungscode des Kunden oder Händler-Checkout vor die Kamera
            halten
          </li>
          <li className="flex gap-3">
            <span className="glass-card flex h-6 w-6 shrink-0 items-center justify-center rounded-full text-xs font-bold text-on-surface">
              2
            </span>
            Betrag eingeben (bei Checkout bereits vorgegeben) und mit PIN
            bestätigen
          </li>
          <li className="flex gap-3">
            <span className="glass-card flex h-6 w-6 shrink-0 items-center justify-center rounded-full text-xs font-bold text-on-surface">
              3
            </span>
            Geld kommt direkt auf dem Konto des Händlers an
          </li>
        </ol>
      </div>

      {/* Zahlungs-Popup */}
      {scannedTarget ? (
        <div
          className="fixed inset-0 z-[70] flex items-end justify-center bg-black/50 backdrop-blur-sm sm:items-center sm:p-4"
          onClick={(event) => {
            if (event.target === event.currentTarget) closePaymentPopup();
          }}
        >
          <div className="max-h-[92dvh] w-full max-w-lg overflow-y-auto rounded-t-2xl bg-background p-5 pb-8 shadow-2xl sm:rounded-2xl">
            <div className="mb-4 flex items-center justify-between">
              <p className="font-label-sm text-label-sm text-primary">
                {scannedTarget.kind === "checkout" ? "Checkout" : "Zahlung"}
              </p>
              <button
                type="button"
                onClick={closePaymentPopup}
                aria-label="Schließen"
                className="glass-card flex h-9 w-9 items-center justify-center rounded-full text-on-surface-variant transition-all hover:opacity-80 active:scale-95"
              >
                <span className="material-symbols-outlined text-lg">close</span>
              </button>
            </div>
            {scannedTarget.kind === "checkout" ? (
              <CheckoutPaymentPopup
                token={scannedTarget.token}
                onClose={closePaymentPopup}
              />
            ) : (
              <PaymentRequestFlow
                recipientUserId={scannedTarget.userId}
                recipientEmail={scannedTarget.displayName}
                returnUrl="/dashboard"
                onClose={closePaymentPopup}
              />
            )}
          </div>
        </div>
      ) : null}
    </div>
  );
}
