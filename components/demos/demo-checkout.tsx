"use client";

import { useState } from "react";
import { formatEuroFromCents } from "@/lib/money";
import { cn } from "@/lib/utils";
import { demoCheckoutSession, demoCustomer } from "@/components/demos/demo-data";
import {
  DemoButton,
  DemoNotice,
  Panel,
  PinDots,
  PinKeypad,
  SectionLabel,
  StatusPill,
  useDemoFeedback,
} from "@/components/demos/demo-ui";

export function DemoCheckout() {
  const { block, toast } = useDemoFeedback();
  const [pin, setPin] = useState("");
  const [error, setError] = useState("");
  const [attempted, setAttempted] = useState(false);

  const remaining = demoCustomer.balanceCents - demoCheckoutSession.amount;

  function handlePin(digit: string) {
    setPin((current) => (current.length >= 4 ? current : `${current}${digit}`));
    setError("");
  }

  function handlePay() {
    if (pin.length !== 4) {
      setError("Bitte gib deine 4-stellige PIN ein.");
      return;
    }

    setAttempted(true);
    block({
      title: "Zahlung nicht ausgeführt",
      description:
        "Das ist eine Demo. Es wurde kein Geld belastet und die PIN wurde nicht geprüft. In der echten RBank wäre die Zahlung jetzt abgeschlossen.",
      icon: "point_of_sale",
    });
  }

  return (
    <div className="grid gap-5 lg:grid-cols-5">
      <div className="lg:col-span-3">
        <div className="glass-card overflow-hidden rounded-3xl">
          <div className="relative overflow-hidden border-b border-white/40 bg-gradient-to-br from-primary/10 via-secondary-container/20 to-transparent px-6 py-7 sm:px-8">
            <div className="pointer-events-none absolute -right-20 -top-20 h-40 w-40 rounded-full bg-secondary-container/30 blur-2xl" />
            <div className="relative flex items-center gap-4">
              <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl bg-primary-container text-lg font-bold text-white">
                KC
              </div>
              <div>
                <div className="flex flex-wrap items-center gap-2">
                  <p className="font-label-sm text-label-sm text-primary">
                    RBank Pay
                  </p>
                  <StatusPill tone="amber">Checkout-Demo</StatusPill>
                </div>
                <h1 className="font-headline-md text-headline-md mt-1 font-bold text-on-surface">
                  Bezahlung an {demoCheckoutSession.merchant.name}
                </h1>
                <p className="mt-1 text-sm text-on-surface-variant">
                  Sicherer Checkout mit PIN-Bestätigung.
                </p>
              </div>
            </div>
          </div>

          <div className="space-y-5 px-6 py-6 sm:px-8">
            <div className="rounded-2xl border border-primary/15 bg-primary/[0.04] p-5">
              <p className="text-xs font-bold uppercase tracking-widest text-primary">
                Betrag
              </p>
              <p className="font-display mt-2 text-5xl font-bold tracking-tight text-on-surface">
                {formatEuroFromCents(demoCheckoutSession.amount)}
              </p>
              <p className="mt-3 text-sm text-on-surface-variant">
                {demoCheckoutSession.description}
              </p>
            </div>

            <div className="rounded-2xl bg-surface-container/60 p-5">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-sm text-on-surface-variant">
                    Hallo, {demoCustomer.displayName}
                  </p>
                  <p className="font-mono text-xs text-on-surface-variant">
                    #{demoCustomer.customerId}
                  </p>
                </div>
                <div className="text-right">
                  <p className="text-xs text-on-surface-variant">Kontostand</p>
                  <p className="font-semibold text-on-surface">
                    {formatEuroFromCents(demoCustomer.balanceCents)}
                  </p>
                </div>
              </div>

              <div className="mt-4 space-y-2 border-t border-white/40 pt-4 text-sm">
                <div className="flex items-center justify-between">
                  <span className="text-on-surface-variant">Belastung</span>
                  <span className="font-semibold text-error">
                    − {formatEuroFromCents(demoCheckoutSession.amount)}
                  </span>
                </div>
                <div className="flex items-center justify-between">
                  <span className="text-on-surface-variant">
                    Verbleibend (Demo)
                  </span>
                  <span className="font-semibold text-on-surface">
                    {formatEuroFromCents(remaining)}
                  </span>
                </div>
                <div className="flex items-center justify-between">
                  <span className="text-on-surface-variant">An</span>
                  <span className="font-semibold text-on-surface">
                    {demoCheckoutSession.merchant.name}
                  </span>
                </div>
              </div>
            </div>

            <div className="rounded-2xl border border-white/40 bg-white/50 p-5">
              <div className="flex items-center justify-between">
                <div>
                  <SectionLabel>PIN bestätigen</SectionLabel>
                  <p className="mt-1 text-xs text-on-surface-variant">
                    {demoCustomer.pinHint}
                  </p>
                </div>
                <span className="material-symbols-outlined text-xl text-primary">
                  lock
                </span>
              </div>

              <div className="mt-4">
                <PinDots filled={pin.length} compact />
              </div>

              <div className="mt-4">
                <PinKeypad
                  onDigit={handlePin}
                  onBackspace={() => {
                    setPin((current) => current.slice(0, -1));
                    setError("");
                  }}
                />
              </div>

              {error ? (
                <p className="mt-3 text-center text-sm text-error">{error}</p>
              ) : null}
            </div>

            <div className="flex flex-col gap-2">
              <DemoButton
                size="lg"
                disabled={pin.length !== 4}
                onClick={handlePay}
              >
                {attempted ? "Erneut versuchen" : "Jetzt bezahlen"}
              </DemoButton>
              <DemoButton
                variant="ghost"
                onClick={() => {
                  setPin("");
                  setAttempted(false);
                  setError("");
                  toast("Zahlung abgebrochen – es wurde nichts belastet.");
                }}
              >
                Abbrechen
              </DemoButton>
            </div>

            <div className="flex items-center justify-center gap-4 text-[11px] text-on-surface-variant/70">
              <span className="inline-flex items-center gap-1">
                <span className="material-symbols-outlined text-sm">lock</span>
                TLS-verschlüsselt
              </span>
              <span className="inline-flex items-center gap-1">
                <span className="material-symbols-outlined text-sm">
                  verified_user
                </span>
                PIN geschützt
              </span>
              <span className="inline-flex items-center gap-1">
                <span className="material-symbols-outlined text-sm">
                  receipt_long
                </span>
                Keine echte Buchung
              </span>
            </div>
          </div>
        </div>
      </div>

      <div className="space-y-4 lg:col-span-2">
        <Panel>
          <SectionLabel>Checkout-Session</SectionLabel>
          <div className="mt-3 space-y-2 text-sm">
            <div className="flex items-center justify-between gap-3">
              <span className="text-on-surface-variant">Händler</span>
              <span className="text-right font-medium text-on-surface">
                {demoCheckoutSession.merchant.name}
              </span>
            </div>
            <div className="flex items-center justify-between gap-3">
              <span className="text-on-surface-variant">Merchant-ID</span>
              <span className="font-mono text-xs text-on-surface">
                {demoCheckoutSession.merchant.merchantId}
              </span>
            </div>
            <div className="flex items-center justify-between gap-3">
              <span className="text-on-surface-variant">Token</span>
              <span className="font-mono text-xs text-on-surface">
                {demoCheckoutSession.token}
              </span>
            </div>
            <div className="flex items-center justify-between gap-3">
              <span className="text-on-surface-variant">Status</span>
              <StatusPill tone="amber">Offen · Demo</StatusPill>
            </div>
          </div>
        </Panel>

        <DemoNotice icon="info">
          Dies ist der öffentliche RBank-Checkout, wie ihn ein Kunde nach dem
          Klick auf „Bezahlen“ sieht. Die PIN-Eingabe funktioniert, aber die
          Zahlung wird nicht ausgeführt.
        </DemoNotice>

        <Panel>
          <SectionLabel>Im Hintergrund</SectionLabel>
          <ul className="mt-3 space-y-2 text-sm text-on-surface-variant">
            {[
              "Session wird vom Händler erstellt",
              "Kunde bestätigt mit seiner RBank-PIN",
              "RBank bucht Betrag und benachrichtigt den Händler",
            ].map((item, index) => (
              <li key={item} className="flex items-start gap-2">
                <span
                  className={cn(
                    "mt-1 h-1.5 w-1.5 shrink-0 rounded-full",
                    index === 2 ? "bg-on-surface-variant/40" : "bg-primary",
                  )}
                />
                {item}
              </li>
            ))}
          </ul>
          <p className="mt-3 rounded-xl bg-surface-container px-3 py-2 text-xs text-on-surface-variant">
            Schritt 3 ist in der Demo deaktiviert.
          </p>
        </Panel>
      </div>
    </div>
  );
}
