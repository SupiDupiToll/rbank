"use client";

import { useEffect, useState } from "react";
import { cn } from "@/lib/utils";
import {
  DemoCard,
  DemoDonationBoxes,
  DemoFestgeld,
  DemoLoanApply,
  DemoLoans,
  DemoMerchants,
  DemoOverview,
  DemoReceivePayment,
  DemoSettings,
  DemoTransactions,
  DemoTransfer,
} from "@/components/demos/demo-customer";
import { DemoAdmin } from "@/components/demos/demo-admin";
import { DemoCheckout } from "@/components/demos/demo-checkout";
import {
  DemoButton,
  DemoFeedbackProvider,
  DemoNavProvider,
  SectionLabel,
  StatusPill,
  type DemoCustomerView,
} from "@/components/demos/demo-ui";

type DemoMode = "customer" | "admin" | "checkout";

type DemoShellProps = {
  initialView?: string;
  initialMode?: string;
  embed?: boolean;
};

const customerNavigation: {
  id: DemoCustomerView;
  label: string;
  icon: string;
}[] = [
  { id: "overview", label: "Übersicht", icon: "home" },
  { id: "transfer", label: "Überweisung", icon: "swap_horiz" },
  { id: "receive", label: "Zahlung", icon: "qr_code_scanner" },
  { id: "transactions", label: "Transaktionen", icon: "receipt_long" },
  { id: "loans", label: "Kredite", icon: "request_quote" },
  { id: "festgeld", label: "Festgeld", icon: "savings" },
  { id: "card", label: "Karte", icon: "credit_card" },
  { id: "merchants", label: "Händler", icon: "storefront" },
  { id: "donations", label: "Spendenboxen", icon: "volunteer_activism" },
  { id: "settings", label: "Einstellungen", icon: "settings" },
];

const viewMeta: Record<
  Exclude<DemoCustomerView, "overview">,
  { title: string; subtitle: string }
> = {
  transfer: {
    title: "Überweisung",
    subtitle:
      "Geld an eine andere Person senden – vom Betrag bis zur PIN. Am Ende wird nichts ausgeführt.",
  },
  receive: {
    title: "Zahlung anfordern",
    subtitle:
      "Dein persönlicher RBank-Code für Zahlungen von anderen Kunden.",
  },
  transactions: {
    title: "Transaktionen",
    subtitle: "Alle Ein- und Ausgänge durchsuchen und filtern.",
  },
  loans: {
    title: "Kredite",
    subtitle: "Laufende Kredite, Raten und offene Anträge im Überblick.",
  },
  "loan-apply": {
    title: "Kredit beantragen",
    subtitle:
      "Produkt, Betrag und Laufzeit wählen – inklusive Ratenvorschau.",
  },
  festgeld: {
    title: "Festgeld",
    subtitle: "Anlagen mit fester Laufzeit, Zinssatz und Fortschritt.",
  },
  card: {
    title: "Karte",
    subtitle: "Die Kartenverwaltung ist in dieser Demo bewusst deaktiviert.",
  },
  merchants: {
    title: "Händler",
    subtitle: "Zahlungseingänge deiner Händlerkonten – schreibgeschützt.",
  },
  donations: {
    title: "Spendenboxen",
    subtitle: "Eigene Sammlungen und alle Spendenboxen im Netzwerk.",
  },
  settings: {
    title: "Einstellungen",
    subtitle: "Profil, PIN und Sicherheit – alles nur Demo-Daten.",
  },
};

function normalizeView(view: string | undefined): DemoCustomerView {
  const match = customerNavigation.find((entry) => entry.id === view);
  return match?.id ?? "overview";
}

function normalizeMode(mode: string | undefined): DemoMode {
  return mode === "admin" || mode === "checkout" ? mode : "customer";
}

function scrollToTop() {
  window.scrollTo({ top: 0, behavior: "smooth" });
}

export function DemoShell({
  initialView,
  initialMode,
  embed = false,
}: DemoShellProps) {
  const [view, setView] = useState<DemoCustomerView>(() =>
    normalizeView(initialView),
  );
  const [mode, setMode] = useState<DemoMode>(() => normalizeMode(initialMode));

  useEffect(() => {
    if (embed) return;

    function onPopState() {
      const next = readLocation();
      setView(next.view);
      setMode(next.mode);
    }

    window.addEventListener("popstate", onPopState);
    return () => window.removeEventListener("popstate", onPopState);
  }, [embed]);

  function pushUrl(nextView: DemoCustomerView, nextMode: DemoMode) {
    if (embed || typeof window === "undefined") return;

    const params = new URLSearchParams();

    if (nextMode === "customer") {
      if (nextView !== "overview") params.set("view", nextView);
    } else {
      params.set("mode", nextMode);
    }

    if (embed) params.set("embed", "1");

    const query = params.toString();
    window.history.pushState({}, "", `/demos${query ? `?${query}` : ""}`);
  }

  function navigate(nextView: DemoCustomerView) {
    if (mode === "customer" && view === nextView) {
      scrollToTop();
      return;
    }

    setView(nextView);
    setMode("customer");
    pushUrl(nextView, "customer");
    scrollToTop();
  }

  function openMode(nextMode: Exclude<DemoMode, "customer">) {
    if (mode === nextMode) {
      scrollToTop();
      return;
    }

    setMode(nextMode);
    pushUrl(view, nextMode);
    scrollToTop();
  }

  function isActive(entryId: DemoCustomerView) {
    if (entryId === "loans") {
      return view === "loans" || view === "loan-apply";
    }

    return view === entryId;
  }

  if (embed) {
    return (
      <DemoFeedbackProvider>
        <DemoNavProvider onNavigate={setView}>
          <div className="min-h-screen bg-background p-4 text-on-background">
            <div className="mx-auto max-w-4xl">{renderCustomerView(view)}</div>
          </div>
        </DemoNavProvider>
      </DemoFeedbackProvider>
    );
  }

  return (
    <DemoFeedbackProvider>
      <div className="min-h-screen bg-background text-on-background">
        <header className="sticky top-0 z-40 border-b border-white/40 bg-background/85 backdrop-blur-xl">
          <div className="mx-auto w-full max-w-7xl px-4 sm:px-6 lg:px-8">
            <div className="flex items-center gap-3 py-3">
              <button
                type="button"
                onClick={() => navigate("overview")}
                className="flex shrink-0 items-center gap-2.5 text-left"
              >
                <span className="flex h-10 w-10 items-center justify-center rounded-2xl bg-gradient-to-br from-primary-container to-secondary-container text-white shadow-lg shadow-primary-container/20">
                  <span className="material-symbols-outlined text-lg">
                    account_balance
                  </span>
                </span>
                <span>
                  <span className="flex items-center gap-2">
                    <span className="font-headline-md text-headline-md leading-none tracking-tight text-primary">
                      RBank
                    </span>
                    <span className="rounded-full bg-primary-container/10 px-2 py-0.5 text-[9px] font-bold uppercase tracking-[0.18em] text-primary">
                      Demo
                    </span>
                  </span>
                  <span className="font-label-sm text-label-sm mt-1 block text-on-surface-variant">
                    Online Banking zum Ausprobieren
                  </span>
                </span>
              </button>

              <div className="ml-auto flex items-center gap-2">
                <span className="hidden items-center gap-2 rounded-full border border-emerald-200/70 bg-emerald-50 px-3 py-1.5 text-[11px] font-semibold text-emerald-700 xl:inline-flex">
                  <span className="h-1.5 w-1.5 rounded-full bg-emerald-500" />
                  Keine echten Buchungen
                </span>

                <DemoButton
                  size="sm"
                  variant={mode === "admin" ? "primary" : "outline"}
                  icon="admin_panel_settings"
                  onClick={() => openMode("admin")}
                  aria-label="Admin-Demo öffnen"
                >
                  <span className="hidden sm:inline">Admin-Demo</span>
                  <span className="sm:hidden">Admin</span>
                </DemoButton>

                <DemoButton
                  size="sm"
                  variant={mode === "checkout" ? "primary" : "outline"}
                  icon="point_of_sale"
                  onClick={() => openMode("checkout")}
                  aria-label="Checkout-Demo öffnen"
                >
                  <span className="hidden sm:inline">Checkout-Demo</span>
                  <span className="sm:hidden">Checkout</span>
                </DemoButton>
              </div>
            </div>

            {mode === "customer" ? (
              <nav className="hide-scrollbar hidden gap-1 overflow-x-auto pb-2 md:flex">
                {customerNavigation.map((entry) => {
                  const active = isActive(entry.id);

                  return (
                    <button
                      key={entry.id}
                      type="button"
                      onClick={() => navigate(entry.id)}
                      className={cn(
                        "flex shrink-0 items-center gap-2 rounded-full px-3.5 py-2 text-sm font-semibold transition-colors",
                        active
                          ? "bg-primary-container/15 text-primary"
                          : "text-on-surface-variant hover:bg-surface-container hover:text-on-surface",
                      )}
                    >
                      <span
                        className="material-symbols-outlined text-[18px]"
                        style={{
                          fontVariationSettings: `'FILL' ${active ? 1 : 0}`,
                        }}
                      >
                        {entry.icon}
                      </span>
                      {entry.label}
                      {entry.id === "card" ? (
                        <span className="material-symbols-outlined text-[14px] text-on-surface-variant/60">
                          lock
                        </span>
                      ) : null}
                    </button>
                  );
                })}
              </nav>
            ) : (
              <div className="flex flex-wrap items-center justify-between gap-2 border-t border-white/30 pb-2 pt-2">
                <div className="flex items-center gap-2">
                  <span className="material-symbols-outlined text-lg text-primary">
                    {mode === "admin" ? "admin_panel_settings" : "point_of_sale"}
                  </span>
                  <span className="text-sm font-semibold text-on-surface">
                    {mode === "admin" ? "Admin-Demo" : "Checkout-Demo"}
                  </span>
                  <StatusPill tone="amber">Nur Vorschau</StatusPill>
                </div>
                <DemoButton
                  size="sm"
                  variant="ghost"
                  icon="arrow_back"
                  onClick={() => navigate("overview")}
                >
                  Zum Kundenbereich
                </DemoButton>
              </div>
            )}
          </div>
        </header>

        <main
          id="demo-top"
          className={cn(
            "mx-auto w-full px-4 pt-6 sm:px-6 lg:px-8",
            mode === "customer"
              ? "max-w-6xl pb-28 md:pb-12"
              : mode === "admin"
                ? "max-w-7xl pb-16"
                : "max-w-6xl pb-16",
          )}
        >
          {mode === "customer" ? (
            <DemoNavProvider onNavigate={navigate}>
              {view !== "overview" ? <ViewIntro view={view} /> : null}
              {renderCustomerView(view)}
            </DemoNavProvider>
          ) : mode === "admin" ? (
            <DemoAdmin />
          ) : (
            <DemoCheckout />
          )}

          <footer className="mt-10 border-t border-white/40 pt-5 text-center text-[11px] text-on-surface-variant/60">
            RBank Demo · Beispieldaten · Keine echten Buchungen · Keine
            Verbindung zu einem echten Konto
          </footer>
        </main>

        {mode === "customer" ? (
          <nav
            className="fixed bottom-0 left-0 right-0 z-40 border-t border-white/40 bg-surface/85 shadow-[0_-10px_30px_rgba(30,58,95,0.10)] backdrop-blur-xl md:hidden"
            style={{
              paddingBottom: "calc(env(safe-area-inset-bottom) + 0.5rem)",
            }}
          >
            <div className="hide-scrollbar mx-auto flex w-full max-w-md items-stretch gap-1 overflow-x-auto px-2 pt-2">
              {customerNavigation.map((entry) => {
                const active = isActive(entry.id);

                return (
                  <button
                    key={entry.id}
                    type="button"
                    onClick={() => navigate(entry.id)}
                    className={cn(
                      "relative flex shrink-0 flex-col items-center justify-center gap-1 rounded-2xl px-3 pb-2 pt-2 transition-all active:scale-90",
                      active
                        ? "text-primary"
                        : "text-on-surface-variant hover:text-primary/80",
                    )}
                  >
                    <span
                      className="material-symbols-outlined text-[22px]"
                      style={{
                        fontVariationSettings: `'FILL' ${active ? 1 : 0}`,
                      }}
                    >
                      {entry.icon}
                    </span>
                    <span className="font-label-sm text-label-sm max-w-[72px] truncate">
                      {entry.label}
                    </span>
                    {active ? (
                      <span className="absolute -bottom-0.5 h-1 w-1 rounded-full bg-secondary-container shadow-[0_0_8px_#5ed8ff]" />
                    ) : null}
                  </button>
                );
              })}
            </div>
          </nav>
        ) : null}
      </div>
    </DemoFeedbackProvider>
  );
}

function ViewIntro({ view }: { view: Exclude<DemoCustomerView, "overview"> }) {
  const meta = viewMeta[view];

  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div>
        <SectionLabel>Kundenbereich</SectionLabel>
        <h1 className="font-display mt-2 text-3xl font-bold tracking-tight text-on-surface sm:text-4xl">
          {meta.title}
        </h1>
        <p className="mt-2 max-w-2xl text-sm leading-relaxed text-on-surface-variant">
          {meta.subtitle}
        </p>
      </div>
      <StatusPill tone="sky" className="px-3 py-1.5">
        <span className="material-symbols-outlined text-sm">visibility</span>
        Demo-Ansicht
      </StatusPill>
    </div>
  );
}

function renderCustomerView(view: DemoCustomerView) {
  switch (view) {
    case "transfer":
      return <DemoTransfer />;
    case "receive":
      return <DemoReceivePayment />;
    case "transactions":
      return <DemoTransactions />;
    case "loans":
      return <DemoLoans />;
    case "loan-apply":
      return <DemoLoanApply />;
    case "festgeld":
      return <DemoFestgeld />;
    case "card":
      return <DemoCard />;
    case "merchants":
      return <DemoMerchants />;
    case "donations":
      return <DemoDonationBoxes />;
    case "settings":
      return <DemoSettings />;
    default:
      return <DemoOverview />;
  }
}

function readLocation(): { view: DemoCustomerView; mode: DemoMode } {
  const params = new URLSearchParams(window.location.search);
  const mode = normalizeMode(params.get("mode") ?? undefined);

  if (mode !== "customer") {
    return { view: "overview", mode };
  }

  return {
    view: normalizeView(params.get("view") ?? undefined),
    mode: "customer",
  };
}
