"use client";

import { useMemo, useState } from "react";
import {
  NumericKeypad,
  appendDigits,
  removeLastDigit,
} from "@/components/ui/numeric-keypad";
import { Stepper } from "@/components/ui/stepper";
import { formatAirFromUnits, formatEuroFromCents } from "@/lib/money";
import { cn } from "@/lib/utils";
import {
  demoCustomer,
  demoDonationBoxes,
  demoFestgeldAccounts,
  demoLoanPayments,
  demoLoanProducts,
  demoLoans,
  demoMerchants,
  demoRecipients,
  demoTransactions,
  type DemoCurrency,
  type DemoFestgeldAccount,
  type DemoLoanProduct,
  type DemoRecipient,
  type DemoTransaction,
} from "@/components/demos/demo-data";
import {
  DemoButton,
  DemoNotice,
  IconButton,
  Money,
  Panel,
  PinDots,
  PinKeypad,
  QrPattern,
  SectionLabel,
  StatusPill,
  formatDemoDate,
  formatDemoMonth,
  initials,
  transactionSourceMeta,
  useDemoFeedback,
  useDemoNav,
} from "@/components/demos/demo-ui";

const DEMO_TODAY = new Date("2026-11-28T12:00:00Z");

function amountLabel(amount: number, currency: DemoCurrency) {
  return currency === "AIR"
    ? formatAirFromUnits(amount)
    : formatEuroFromCents(amount);
}

function festivalInterestCents(account: DemoFestgeldAccount) {
  const start = new Date(account.startDate).getTime();
  const end = new Date(account.endDate).getTime();
  const days = Math.max(1, Math.round((end - start) / (24 * 60 * 60 * 1000)));

  return Math.round(account.amount * (account.interestRate / 100) * (days / 365));
}

function festivalProgress(account: DemoFestgeldAccount) {
  if (account.status !== "ACTIVE") return 1;

  const start = new Date(account.startDate).getTime();
  const end = new Date(account.endDate).getTime();
  const now = DEMO_TODAY.getTime();
  const progress = (now - start) / Math.max(1, end - start);

  return Math.min(1, Math.max(0, progress));
}

function monthlyRate(amountCents: number, interestRate: number, months: number) {
  if (amountCents <= 0 || months <= 0) return 0;

  const monthlyInterest = interestRate / 100 / 12;

  if (monthlyInterest === 0) {
    return Math.round(amountCents / months);
  }

  return Math.round(
    (amountCents * monthlyInterest) /
      (1 - Math.pow(1 + monthlyInterest, -months)),
  );
}

/* ------------------------------------------------------------------ */
/* Übersicht                                                           */
/* ------------------------------------------------------------------ */

const quickActions = [
  { label: "Überweisen", icon: "send", view: "transfer" as const, primary: true },
  { label: "Zahlung", icon: "qr_code_scanner", view: "receive" as const },
  { label: "Verlauf", icon: "receipt_long", view: "transactions" as const },
  { label: "Festgeld", icon: "savings", view: "festgeld" as const },
];

export function DemoOverview() {
  const navigate = useDemoNav();
  const { toast } = useDemoFeedback();
  const festgeldTotal = demoFestgeldAccounts
    .filter((account) => account.status !== "PAID_OUT")
    .reduce((sum, account) => sum + account.amount, 0);
  const loanDebt = demoLoans
    .filter((loan) => loan.status === "ACTIVE")
    .reduce((sum, loan) => sum + loan.remainingAmount, 0);
  const total = demoCustomer.balanceCents + festgeldTotal - loanDebt;
  const recent = demoTransactions.slice(0, 5);

  return (
    <div className="space-y-8 pb-10">
      <section className="glass-card mesh-gradient relative overflow-hidden rounded-[28px] px-6 py-8 sm:px-10 sm:py-10">
        <div className="pointer-events-none absolute -right-16 -top-16 h-56 w-56 rounded-full bg-secondary-container/20 blur-3xl" />
        <div className="pointer-events-none absolute -bottom-24 left-10 h-56 w-56 rounded-full bg-primary-fixed/50 blur-3xl" />

        <div className="relative flex flex-wrap items-start justify-between gap-5">
          <div>
            <div className="inline-flex items-center gap-2 rounded-full bg-white/70 px-3 py-1.5 text-on-surface-variant">
              <span className="material-symbols-outlined text-base text-primary">
                account_balance_wallet
              </span>
              <span className="font-label-sm text-label-sm">Girokonto · EUR</span>
              <span className="material-symbols-outlined text-base">
                keyboard_arrow_down
              </span>
            </div>

            <p className="font-label-sm text-label-sm mt-6 text-on-surface-variant">
              Gesamter Kontostand
            </p>
            <p className="font-display mt-2 text-5xl font-bold tracking-tight text-on-surface sm:text-6xl">
              {formatEuroFromCents(total)}
            </p>
            <p className="mt-3 max-w-md text-sm leading-relaxed text-on-surface-variant">
              Girokonto {formatEuroFromCents(demoCustomer.balanceCents)} ·
              Festgeld {formatEuroFromCents(festgeldTotal)} · Kredit{" "}
              {formatEuroFromCents(loanDebt)}
            </p>
          </div>

          <StatusPill tone="sky" className="px-3 py-1.5">
            <span className="material-symbols-outlined text-sm">visibility</span>
            Demo-Konto
          </StatusPill>
        </div>

        <div className="relative mt-8 flex flex-wrap gap-5 sm:gap-8">
          {quickActions.map((action) => (
            <button
              key={action.view}
              type="button"
              onClick={() => navigate(action.view)}
              className="group flex flex-col items-center gap-2"
            >
              <span
                className={cn(
                  "relative flex h-14 w-14 items-center justify-center rounded-full transition-transform group-active:scale-95",
                  action.primary
                    ? "bg-primary-container text-white shadow-[0_0_20px_rgba(94,216,255,0.35)]"
                    : "glass-card text-on-surface",
                )}
              >
                <span className="material-symbols-outlined text-xl">
                  {action.icon}
                </span>
              </span>
              <span className="font-label-sm text-label-sm text-on-surface-variant">
                {action.label}
              </span>
            </button>
          ))}
        </div>
      </section>

      <section className="grid gap-4 lg:grid-cols-5">
        <Panel className="lg:col-span-3">
          <div className="mb-5 flex items-center justify-between">
            <div>
              <SectionLabel>Letzte Aktivitäten</SectionLabel>
              <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                Dein Verlauf
              </h2>
            </div>
            <IconButton
              icon="arrow_forward"
              label="Alle Transaktionen anzeigen"
              onClick={() => navigate("transactions")}
            />
          </div>

          <div className="space-y-1">
            {recent.map((transaction) => (
              <TransactionRow key={transaction.id} transaction={transaction} />
            ))}
          </div>
        </Panel>

        <button
          type="button"
          onClick={() =>
            toast("Das ist die Demo – die RBank 2.0 Aktion hat keine Funktion.")
          }
          className="glass-card mesh-gradient group relative flex min-h-[260px] flex-col justify-end overflow-hidden rounded-2xl p-6 text-left"
        >
          <div className="absolute -right-10 -top-10 flex h-48 w-48 items-center justify-center opacity-80">
            <span className="material-symbols-outlined text-[7rem] text-primary/60 transition-transform duration-500 group-hover:scale-105">
              account_balance
            </span>
          </div>
          <div className="relative z-10">
            <StatusPill tone="sky">Neu</StatusPill>
            <h3 className="font-headline-md text-headline-md mt-3 text-on-surface">
              RBank 2.0 ist da
            </h3>
            <p className="mt-2 text-sm leading-relaxed text-on-surface-variant">
              Entdecke das neue Design – schnell, klar und aufgeräumt.
            </p>
            <span className="mt-4 inline-flex items-center gap-1 text-sm font-semibold text-primary">
              Mehr erfahren
              <span className="material-symbols-outlined text-base">
                arrow_forward
              </span>
            </span>
          </div>
        </button>
      </section>

      <section>
        <div className="mb-4 flex items-center justify-between">
          <SectionLabel>Konten</SectionLabel>
          <span className="text-xs text-on-surface-variant/70">
            Beispieldaten
          </span>
        </div>
        <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
          <AccountCard
            title="Girokonto"
            icon="euro"
            amount={formatEuroFromCents(demoCustomer.balanceCents)}
            hint="Verfügbar in EUR"
            onClick={() => navigate("transactions")}
          />
          <AccountCard
            title="AirCoin"
            icon="currency_bitcoin"
            amount={formatAirFromUnits(demoCustomer.airBalance)}
            hint="Interne Prämienwährung"
            onClick={() => navigate("transfer")}
          />
          <AccountCard
            title="Festgeld"
            icon="savings"
            amount={formatEuroFromCents(festgeldTotal)}
            hint={`${demoFestgeldAccounts.length} Konten`}
            onClick={() => navigate("festgeld")}
          />
          <AccountCard
            title="Kredit"
            icon="request_quote"
            amount={formatEuroFromCents(loanDebt)}
            hint="Offener Betrag"
            onClick={() => navigate("loans")}
            tone="danger"
          />
        </div>
      </section>

      <section>
        <SectionLabel>Mehr</SectionLabel>
        <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          <MoreTile
            icon="request_quote"
            label="Kredite"
            description="Raten, Anträge und Konditionen"
            onClick={() => navigate("loans")}
          />
          <MoreTile
            icon="storefront"
            label="Händler"
            description="Zahlungseingänge deiner Shops"
            onClick={() => navigate("merchants")}
          />
          <MoreTile
            icon="credit_card"
            label="Karte"
            description="In dieser Demo nicht verfügbar"
            onClick={() => navigate("card")}
            locked
          />
          <MoreTile
            icon="volunteer_activism"
            label="Spendenboxen"
            description="Eigene Sammlungen und Netzwerk"
            onClick={() => navigate("donations")}
          />
          <MoreTile
            icon="settings"
            label="Einstellungen"
            description="Profil, PIN und Sicherheit"
            onClick={() => navigate("settings")}
          />
          <div className="glass-card flex items-center gap-4 rounded-2xl p-4">
            <span className="material-symbols-outlined text-xl text-on-surface-variant">
              badge
            </span>
            <div>
              <p className="text-xs text-on-surface-variant">Kundennummer</p>
              <p className="font-mono text-sm tracking-widest text-on-surface">
                {demoCustomer.customerId}
              </p>
            </div>
          </div>
        </div>
      </section>

      <DemoNotice icon="info">
        Du befindest dich in einer interaktiven Demo. Alle Konten, Umsätze und
        Personen sind frei erfunden. Buchungen, Überweisungen und Kartenaktionen
        werden nicht ausgeführt.
      </DemoNotice>
    </div>
  );
}

function TransactionRow({ transaction }: { transaction: DemoTransaction }) {
  const meta = transactionSourceMeta[transaction.source];
  const incoming = transaction.type === "INCOMING";

  return (
    <div className="flex items-center justify-between gap-3 rounded-xl px-2 py-2.5 transition-colors hover:bg-surface-container/70">
      <div className="flex min-w-0 items-center gap-3">
        <div className="glass-card flex h-10 w-10 shrink-0 items-center justify-center rounded-full">
          <span className="material-symbols-outlined text-lg text-primary">
            {meta.icon}
          </span>
        </div>
        <div className="min-w-0">
          <p className="truncate text-sm font-semibold text-on-surface">
            {transaction.description}
          </p>
          <p className="font-label-sm text-label-sm truncate text-on-surface-variant">
            {formatDemoDate(transaction.date)} · {meta.label}
          </p>
        </div>
      </div>
      <p
        className={cn(
          "shrink-0 text-sm font-bold",
          incoming ? "text-secondary" : "text-on-surface",
        )}
      >
        {incoming ? "+" : "−"}
        {amountLabel(transaction.amount, transaction.currency)}
      </p>
    </div>
  );
}

function AccountCard({
  title,
  icon,
  amount,
  hint,
  onClick,
  tone = "default",
}: {
  title: string;
  icon: string;
  amount: string;
  hint: string;
  onClick: () => void;
  tone?: "default" | "danger";
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="glass-card group rounded-2xl p-5 text-left transition-colors hover:bg-surface-container"
    >
      <div className="flex items-center gap-3">
        <span
          className={cn(
            "glass-card flex h-10 w-10 items-center justify-center rounded-full",
            tone === "danger" ? "text-error" : "text-primary",
          )}
        >
          <span className="material-symbols-outlined">{icon}</span>
        </span>
        <span className="font-headline-md text-headline-md text-on-surface">
          {title}
        </span>
        <span className="material-symbols-outlined ml-auto text-base text-on-surface-variant/50 transition-transform group-hover:translate-x-0.5">
          arrow_forward
        </span>
      </div>
      <p
        className={cn(
          "font-display mt-6 text-3xl font-bold tracking-tight",
          tone === "danger" ? "text-error" : "text-on-surface",
        )}
      >
        {amount}
      </p>
      <p className="font-label-sm text-label-sm mt-1 text-on-surface-variant">
        {hint}
      </p>
    </button>
  );
}

function MoreTile({
  icon,
  label,
  description,
  onClick,
  locked = false,
}: {
  icon: string;
  label: string;
  description: string;
  onClick: () => void;
  locked?: boolean;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className="glass-card flex items-center gap-4 rounded-2xl p-4 text-left transition-colors hover:bg-surface-container"
    >
      <span
        className={cn(
          "flex h-11 w-11 shrink-0 items-center justify-center rounded-xl",
          locked
            ? "bg-surface-container-high text-on-surface-variant"
            : "bg-primary-container/10 text-primary",
        )}
      >
        <span className="material-symbols-outlined text-xl">{icon}</span>
      </span>
      <span className="min-w-0 flex-1">
        <span className="flex items-center gap-2">
          <span className="text-sm font-semibold text-on-surface">{label}</span>
          {locked ? (
            <span className="material-symbols-outlined text-sm text-on-surface-variant">
              lock
            </span>
          ) : null}
        </span>
        <span className="mt-0.5 block truncate text-xs text-on-surface-variant">
          {description}
        </span>
      </span>
      <span className="material-symbols-outlined text-base text-on-surface-variant/50">
        chevron_right
      </span>
    </button>
  );
}

/* ------------------------------------------------------------------ */
/* Überweisung                                                         */
/* ------------------------------------------------------------------ */

const TRANSFER_STEPS = ["Betrag", "Empfänger", "Notiz", "Prüfen", "PIN"];

export function DemoTransfer() {
  const { block } = useDemoFeedback();
  const [step, setStep] = useState(0);
  const [currency, setCurrency] = useState<DemoCurrency>("EUR");
  const [amountDigits, setAmountDigits] = useState("");
  const [query, setQuery] = useState("");
  const [recipient, setRecipient] = useState<DemoRecipient | null>(null);
  const [note, setNote] = useState("");
  const [pin, setPin] = useState("");
  const [error, setError] = useState("");

  const amount = Number(amountDigits || "0");
  const available =
    currency === "EUR" ? demoCustomer.balanceCents : demoCustomer.airBalance;
  const formattedAmount = amountLabel(amount, currency);
  const filteredRecipients = demoRecipients.filter((entry) => {
    const search = query.trim().toLowerCase();

    if (!search) return true;

    return (
      entry.displayName.toLowerCase().includes(search) ||
      entry.customerId.includes(search) ||
      entry.email.toLowerCase().includes(search)
    );
  });

  function goToStep(next: number) {
    setError("");
    setStep(next);
    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  function validateAmount() {
    if (amount <= 0) {
      setError("Bitte gib einen Betrag ein.");
      return false;
    }

    if (amount > available) {
      setError(
        currency === "EUR"
          ? "Der verfügbare Kontostand reicht nicht aus."
          : "So viele AirCoins hast du nicht.",
      );
      return false;
    }

    return true;
  }

  function handleConfirm() {
    if (pin.length !== 4) {
      setError("Bitte gib deine 4-stellige PIN ein.");
      return;
    }

    block({
      title: "Überweisung nicht ausgeführt",
      description:
        "Das ist eine Demo. Es wurde kein Geld überwiesen und die PIN wurde nicht geprüft. In der echten RBank würde die Überweisung jetzt ausgeführt.",
      icon: "swap_horiz",
    });
  }

  function handlePinDigit(digit: string) {
    setPin((current) => (current.length >= 4 ? current : `${current}${digit}`));
    setError("");
  }

  function resetTransfer() {
    setStep(0);
    setAmountDigits("");
    setQuery("");
    setRecipient(null);
    setNote("");
    setPin("");
    setCurrency("EUR");
    setError("");
  }

  return (
    <div className="space-y-6">
      <DemoNotice icon="lock">
        Du kannst den kompletten Ablauf durchklicken. Am Ende wird die
        Überweisung nicht ausgeführt.
      </DemoNotice>

      <Stepper steps={TRANSFER_STEPS} current={step} />

      {step === 0 ? (
        <Panel className="space-y-6">
          <div className="flex rounded-2xl bg-surface-container p-1">
            {(["EUR", "AIR"] as const).map((option) => (
              <button
                key={option}
                type="button"
                onClick={() => {
                  setCurrency(option);
                  setAmountDigits("");
                  setError("");
                }}
                className={cn(
                  "flex-1 rounded-xl py-2 text-sm font-semibold transition-all",
                  currency === option
                    ? "bg-primary-container text-white glow-effect"
                    : "text-on-surface-variant hover:text-on-surface",
                )}
              >
                {option}
              </button>
            ))}
          </div>

          <div className="text-center">
            <p className="text-sm text-on-surface-variant">Betrag</p>
            <p className="font-display mt-2 break-words text-5xl font-bold tracking-tight text-on-surface">
              {formattedAmount}
            </p>
            <button
              type="button"
              onClick={() => {
                setAmountDigits(String(available));
                setError("");
              }}
              className="mt-3 inline-flex items-center gap-1 rounded-full bg-surface-container px-3 py-1 text-sm font-medium text-primary transition hover:bg-surface-container-high"
            >
              <span className="material-symbols-outlined text-base">
                account_balance_wallet
              </span>
              {amountLabel(available, currency)}
            </button>
          </div>

          <NumericKeypad
            onAppend={(digits) =>
              setAmountDigits((current) => appendDigits(current, digits, 9))
            }
            onBackspace={() =>
              setAmountDigits((current) => removeLastDigit(current))
            }
          />

          {error ? <p className="text-center text-sm text-error">{error}</p> : null}

          <DemoButton
            className="w-full"
            size="lg"
            disabled={amount <= 0}
            onClick={() => {
              if (validateAmount()) goToStep(1);
            }}
          >
            Weiter
          </DemoButton>
        </Panel>
      ) : null}

      {step === 1 ? (
        <Panel className="space-y-5">
          <div>
            <h3 className="font-headline-md text-headline-md text-on-surface">
              Wem willst du {formattedAmount} senden?
            </h3>
            <p className="mt-2 text-sm text-on-surface-variant">
              Suche in den Demo-Kontakten nach Name, Kundennummer oder E-Mail.
            </p>
          </div>

          <div className="relative">
            <span className="material-symbols-outlined pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-on-surface-variant">
              search
            </span>
            <input
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              placeholder="Name, Kundennummer oder E-Mail"
              className="w-full rounded-2xl border border-white/50 bg-white/70 p-4 pl-12 text-on-surface outline-none placeholder:text-on-surface-variant/70 focus:ring-2 focus:ring-primary"
            />
          </div>

          <div className="space-y-1.5">
            {filteredRecipients.length === 0 ? (
              <p className="rounded-2xl bg-surface-container px-4 py-6 text-center text-sm text-on-surface-variant">
                Kein Demo-Empfänger gefunden.
              </p>
            ) : (
              filteredRecipients.map((entry) => {
                const selected = recipient?.customerId === entry.customerId;

                return (
                  <button
                    key={entry.customerId}
                    type="button"
                    onClick={() => {
                      setRecipient(entry);
                      setQuery(entry.displayName);
                      setError("");
                    }}
                    className={cn(
                      "flex w-full items-center gap-3 rounded-2xl border px-4 py-3 text-left transition-all",
                      selected
                        ? "border-primary/30 bg-primary/[0.06]"
                        : "border-transparent bg-surface-container/60 hover:bg-surface-container",
                    )}
                  >
                    <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-primary-container text-sm font-bold text-white">
                      {initials(entry.displayName)}
                    </span>
                    <span className="min-w-0 flex-1">
                      <span className="block truncate text-sm font-semibold text-on-surface">
                        {entry.displayName}
                      </span>
                      <span className="font-label-sm text-label-sm block truncate text-on-surface-variant">
                        #{entry.customerId} · {entry.email}
                      </span>
                    </span>
                    <span
                      className={cn(
                        "material-symbols-outlined text-xl",
                        selected ? "text-primary" : "text-on-surface-variant/40",
                      )}
                    >
                      {selected ? "check_circle" : "chevron_right"}
                    </span>
                  </button>
                );
              })
            )}
          </div>

          {error ? <p className="text-sm text-error">{error}</p> : null}

          <div className="flex flex-col gap-3 sm:flex-row">
            <DemoButton
              variant="outline"
              className="sm:flex-1"
              onClick={() => goToStep(0)}
            >
              Zurück
            </DemoButton>
            <DemoButton
              className="sm:flex-[2]"
              disabled={!recipient}
              onClick={() => goToStep(2)}
            >
              Weiter
            </DemoButton>
          </div>
        </Panel>
      ) : null}

      {step === 2 ? (
        <Panel className="space-y-5">
          <div>
            <h3 className="font-headline-md text-headline-md text-on-surface">
              Möchtest du etwas dazuschreiben?
            </h3>
            <p className="mt-2 text-sm text-on-surface-variant">
              Der Verwendungszweck ist optional.
            </p>
          </div>

          <div>
            <label className="text-sm font-semibold text-on-surface">
              Notiz (optional)
            </label>
            <textarea
              value={note}
              onChange={(event) => setNote(event.target.value)}
              maxLength={120}
              rows={4}
              placeholder="Lunch, Geschenk, Rückzahlung …"
              className="mt-2 w-full resize-none rounded-2xl border border-white/50 bg-white/70 p-4 text-on-surface outline-none placeholder:text-on-surface-variant/70 focus:ring-2 focus:ring-primary"
            />
            <p className="mt-1 text-right text-xs text-on-surface-variant">
              {note.length}/120
            </p>
          </div>

          <div className="flex flex-col gap-3 sm:flex-row">
            <DemoButton
              variant="outline"
              className="sm:flex-1"
              onClick={() => goToStep(1)}
            >
              Zurück
            </DemoButton>
            <DemoButton
              variant="outline"
              className="sm:flex-1"
              onClick={() => {
                setNote("");
                goToStep(3);
              }}
            >
              Überspringen
            </DemoButton>
            <DemoButton className="sm:flex-[2]" onClick={() => goToStep(3)}>
              Weiter
            </DemoButton>
          </div>
        </Panel>
      ) : null}

      {step === 3 ? (
        <Panel className="space-y-5">
          <div>
            <h3 className="font-headline-md text-headline-md text-on-surface">
              Alles korrekt?
            </h3>
            <p className="mt-2 text-sm text-on-surface-variant">
              Bitte prüfe deine Angaben. Du kannst jeden Punkt noch ändern.
            </p>
          </div>

          <div className="glass-card divide-y divide-white/40 overflow-hidden rounded-2xl bg-white/50">
            <ReviewRow
              icon="payments"
              label="Betrag"
              value={`${formattedAmount} · ${currency}`}
              onEdit={() => goToStep(0)}
            />
            <ReviewRow
              icon="person"
              label="Empfänger"
              value={
                recipient
                  ? `${recipient.displayName} · #${recipient.customerId}`
                  : "—"
              }
              onEdit={() => goToStep(1)}
            />
            <ReviewRow
              icon="sticky_note_2"
              label="Notiz"
              value={note.trim() || "—"}
              onEdit={() => goToStep(2)}
            />
          </div>

          <div className="flex flex-col gap-3 sm:flex-row">
            <DemoButton
              variant="outline"
              className="sm:flex-1"
              onClick={() => goToStep(2)}
            >
              Zurück
            </DemoButton>
            <DemoButton
              className="sm:flex-[2]"
              onClick={() => {
                setPin("");
                setError("");
                goToStep(4);
              }}
            >
              Weiter zur PIN
            </DemoButton>
          </div>
        </Panel>
      ) : null}

      {step === 4 ? (
        <Panel className="space-y-6">
          <div className="text-center">
            <p className="font-label-sm text-label-sm text-primary">
              Schritt 5 · Bestätigen
            </p>
            <h3 className="font-headline-md text-headline-md mt-2 text-on-surface">
              PIN eingeben
            </h3>
            <p className="mt-2 text-sm text-on-surface-variant">
              {formattedAmount} an {recipient?.displayName}
            </p>
          </div>

          <PinDots filled={pin.length} />
          <PinKeypad
            onDigit={handlePinDigit}
            onBackspace={() => {
              setPin((current) => current.slice(0, -1));
              setError("");
            }}
          />

          <p className="text-center text-xs text-on-surface-variant">
            {demoCustomer.pinHint}
          </p>

          {error ? <p className="text-center text-sm text-error">{error}</p> : null}

          <div className="flex flex-col gap-3">
            <DemoButton
              size="lg"
              disabled={pin.length !== 4}
              onClick={handleConfirm}
            >
              Überweisung bestätigen
            </DemoButton>
            <DemoButton variant="ghost" onClick={resetTransfer}>
              Abbrechen
            </DemoButton>
          </div>
        </Panel>
      ) : null}
    </div>
  );
}

function ReviewRow({
  icon,
  label,
  value,
  onEdit,
}: {
  icon: string;
  label: string;
  value: string;
  onEdit: () => void;
}) {
  return (
    <div className="flex items-center gap-4 p-4">
      <span className="material-symbols-outlined text-on-surface-variant">
        {icon}
      </span>
      <div className="min-w-0 flex-1">
        <p className="text-xs text-on-surface-variant">{label}</p>
        <p className="truncate text-sm font-semibold text-on-surface">{value}</p>
      </div>
      <button
        type="button"
        onClick={onEdit}
        aria-label={`${label} bearbeiten`}
        className="shrink-0 rounded-full p-1.5 text-on-surface-variant transition-colors hover:bg-surface-container hover:text-primary"
      >
        <span className="material-symbols-outlined text-lg">edit</span>
      </button>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Zahlung anfordern                                                   */
/* ------------------------------------------------------------------ */

export function DemoReceivePayment() {
  const { block, toast } = useDemoFeedback();
  const [amountCents, setAmountCents] = useState(2500);

  async function copyLink() {
    const link = `https://rbank.demo/pay/${demoCustomer.customerId}?amount=${(
      amountCents / 100
    ).toFixed(2)}`;

    try {
      await navigator.clipboard.writeText(link);
      toast("Demo-Zahlungslink kopiert");
    } catch {
      toast("Demo-Link: rbank.demo/pay/47291836");
    }
  }

  return (
    <div className="grid gap-5 lg:grid-cols-2">
      <Panel className="flex flex-col items-center justify-center py-8">
        <StatusPill tone="sky">Dein RBank-Code</StatusPill>
        <div className="mt-5 w-full max-w-[260px]">
          <QrPattern value={`${demoCustomer.customerId}:${amountCents}`} />
        </div>
        <p className="font-headline-md text-headline-md mt-5 text-on-surface">
          {demoCustomer.displayName}
        </p>
        <p className="font-mono text-sm tracking-widest text-on-surface-variant">
          #{demoCustomer.customerId}
        </p>
        <p className="mt-4 text-center text-sm text-on-surface-variant">
          Andere RBank-Kunden scannen diesen Code und senden dir Geld.
        </p>
        <p className="mt-1 text-center text-xs text-on-surface-variant/70">
          Demo-Platzhalter · kein echter QR-Code
        </p>
      </Panel>

      <div className="space-y-4">
        <Panel>
          <SectionLabel>Betrag anfordern</SectionLabel>
          <p className="font-display mt-3 text-4xl font-bold tracking-tight text-on-surface">
            {formatEuroFromCents(amountCents)}
          </p>
          <div className="mt-4 flex flex-wrap gap-2">
            {[1000, 2500, 5000, 10000].map((value) => (
              <button
                key={value}
                type="button"
                onClick={() => setAmountCents(value)}
                className={cn(
                  "rounded-full px-4 py-2 text-sm font-semibold transition-colors",
                  amountCents === value
                    ? "bg-primary-container text-white"
                    : "bg-surface-container text-on-surface-variant hover:bg-surface-container-high",
                )}
              >
                {formatEuroFromCents(value)}
              </button>
            ))}
          </div>
          <div className="mt-5 flex flex-col gap-2 sm:flex-row">
            <DemoButton
              className="sm:flex-1"
              icon="content_copy"
              onClick={copyLink}
            >
              Link kopieren
            </DemoButton>
            <DemoButton
              variant="outline"
              className="sm:flex-1"
              icon="qr_code_scanner"
              onClick={() =>
                block({
                  title: "Scanner nicht verfügbar",
                  description:
                    "In der Demo gibt es keinen Zugriff auf deine Kamera. Ein echter QR-Scan startet nur in der RBank-App.",
                  icon: "qr_code_scanner",
                })
              }
            >
              QR scannen
            </DemoButton>
          </div>
        </Panel>

        <DemoNotice icon="info">
          Der QR-Code ist ein dekorativer Platzhalter. In der echten App würde
          der gescannte Code eine Zahlung mit Betrag und PIN öffnen.
        </DemoNotice>

        <Panel>
          <SectionLabel>So funktioniert es</SectionLabel>
          <ol className="mt-3 space-y-3 text-sm text-on-surface-variant">
            {[
              "Gegenüber scannt deinen QR-Code mit der RBank-App.",
              "Betrag wird automatisch übernommen.",
              "Die Zahlung wird mit der PIN bestätigt.",
            ].map((item, index) => (
              <li key={item} className="flex items-start gap-3">
                <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-primary-container text-xs font-bold text-white">
                  {index + 1}
                </span>
                <span>{item}</span>
              </li>
            ))}
          </ol>
        </Panel>
      </div>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Transaktionen                                                       */
/* ------------------------------------------------------------------ */

type TransactionFilter = "ALL" | DemoCurrency;

export function DemoTransactions() {
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<TransactionFilter>("ALL");

  const eurTransactions = demoTransactions.filter(
    (transaction) => transaction.currency === "EUR",
  );
  const incoming = eurTransactions
    .filter((transaction) => transaction.type === "INCOMING")
    .reduce((sum, transaction) => sum + transaction.amount, 0);
  const outgoing = eurTransactions
    .filter((transaction) => transaction.type === "OUTGOING")
    .reduce((sum, transaction) => sum + transaction.amount, 0);
  const airNet = demoTransactions
    .filter((transaction) => transaction.currency === "AIR")
    .reduce(
      (sum, transaction) =>
        sum + (transaction.type === "INCOMING" ? transaction.amount : -transaction.amount),
      0,
    );

  const filtered = demoTransactions.filter((transaction) => {
    const matchesFilter =
      filter === "ALL" || transaction.currency === filter;
    const search = query.trim().toLowerCase();
    const matchesSearch =
      !search ||
      transaction.description.toLowerCase().includes(search) ||
      (transaction.counterparty ?? "").toLowerCase().includes(search) ||
      transactionSourceMeta[transaction.source].label
        .toLowerCase()
        .includes(search);

    return matchesFilter && matchesSearch;
  });

  const groups = useMemo(() => {
    const map = new Map<string, DemoTransaction[]>();

    for (const transaction of filtered) {
      const key = transaction.date.slice(0, 7);
      const list = map.get(key) ?? [];
      list.push(transaction);
      map.set(key, list);
    }

    return Array.from(map.entries());
  }, [filtered]);

  return (
    <div className="space-y-5">
      <div className="grid gap-3 sm:grid-cols-3">
        <Panel className="bg-emerald-50/70">
          <SectionLabel>Eingänge</SectionLabel>
          <p className="font-display mt-2 text-2xl font-bold text-emerald-700">
            +{formatEuroFromCents(incoming)}
          </p>
        </Panel>
        <Panel className="bg-rose-50/70">
          <SectionLabel>Ausgänge</SectionLabel>
          <p className="font-display mt-2 text-2xl font-bold text-rose-700">
            −{formatEuroFromCents(outgoing)}
          </p>
        </Panel>
        <Panel className="bg-sky-50/70">
          <SectionLabel>AirCoin</SectionLabel>
          <p className="font-display mt-2 text-2xl font-bold text-sky-700">
            {formatAirFromUnits(airNet)}
          </p>
        </Panel>
      </div>

      <Panel className="space-y-4">
        <div className="relative">
          <span className="material-symbols-outlined pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-on-surface-variant">
            search
          </span>
          <input
            value={query}
            onChange={(event) => setQuery(event.target.value)}
            placeholder="Suchen…"
            className="w-full rounded-2xl border border-white/50 bg-white/70 p-4 pl-12 text-on-surface outline-none placeholder:text-on-surface-variant/70 focus:ring-2 focus:ring-primary"
          />
        </div>

        <div className="flex flex-wrap gap-2">
          {(
            [
              ["ALL", "Alle"],
              ["EUR", "Euro"],
              ["AIR", "AirCoin"],
            ] as const
          ).map(([value, label]) => (
            <button
              key={value}
              type="button"
              onClick={() => setFilter(value)}
              className={cn(
                "rounded-full px-4 py-2 text-sm font-semibold transition-colors",
                filter === value
                  ? "bg-primary-container text-white"
                  : "bg-surface-container text-on-surface-variant hover:bg-surface-container-high",
              )}
            >
              {label}
            </button>
          ))}
        </div>
      </Panel>

      {groups.length === 0 ? (
        <Panel className="py-12 text-center">
          <span className="material-symbols-outlined text-4xl text-on-surface-variant">
            receipt_long
          </span>
          <p className="mt-3 text-sm text-on-surface-variant">
            Keine Transaktionen gefunden.
          </p>
        </Panel>
      ) : (
        groups.map(([month, items]) => (
          <section key={month}>
            <SectionLabel>{formatDemoMonth(`${month}-01`)}</SectionLabel>
            <div className="mt-2 space-y-1">
              {items.map((transaction) => (
                <TransactionRow key={transaction.id} transaction={transaction} />
              ))}
            </div>
          </section>
        ))
      )}
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Kredite                                                             */
/* ------------------------------------------------------------------ */

const loanStatusMeta = {
  ACTIVE: { label: "Aktiv", tone: "sky" as const },
  PENDING: { label: "Beantragt", tone: "amber" as const },
  COMPLETED: { label: "Abbezahlt", tone: "slate" as const },
};

export function DemoLoans() {
  const navigate = useDemoNav();
  const { block } = useDemoFeedback();
  const [selectedId, setSelectedId] = useState(demoLoans[0].id);
  const selectedLoan = demoLoans.find((loan) => loan.id === selectedId) ?? demoLoans[0];
  const activeLoans = demoLoans.filter((loan) => loan.status === "ACTIVE");
  const totalRemaining = activeLoans.reduce(
    (sum, loan) => sum + loan.remainingAmount,
    0,
  );
  const totalBorrowed = activeLoans.reduce((sum, loan) => sum + loan.amount, 0);
  const nextPayment = demoLoanPayments.find((payment) => payment.status === "SCHEDULED");
  const status = loanStatusMeta[selectedLoan.status];
  const progress =
    selectedLoan.amount > 0
      ? Math.min(
          100,
          Math.round(
            ((selectedLoan.amount - selectedLoan.remainingAmount) /
              selectedLoan.amount) *
              100,
          ),
        )
      : 100;

  return (
    <div className="space-y-6">
      <section className="glass-card mesh-gradient relative overflow-hidden rounded-[28px] p-6 sm:p-8">
        <div className="pointer-events-none absolute -right-16 -top-16 h-48 w-48 rounded-full bg-sky-200/30 blur-3xl" />
        <div className="relative flex flex-wrap items-start justify-between gap-4">
          <div>
            <SectionLabel>Kredite gesamt</SectionLabel>
            <p className="font-display mt-2 text-4xl font-bold tracking-tight text-on-surface sm:text-5xl">
              {formatEuroFromCents(totalBorrowed)}
            </p>
            <div className="mt-5 flex gap-8 text-sm">
              <div>
                <p className="text-on-surface-variant">Offener Betrag</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {formatEuroFromCents(totalRemaining)}
                </p>
              </div>
              <div>
                <p className="text-on-surface-variant">Aktive Kredite</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {activeLoans.length}
                </p>
              </div>
            </div>
          </div>
          <DemoButton icon="add" onClick={() => navigate("loan-apply")}>
            Beantragen
          </DemoButton>
        </div>
      </section>

      {nextPayment ? (
        <Panel className="border-sky-200/60 bg-sky-50/60">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <SectionLabel>Nächste Rate</SectionLabel>
              <p className="mt-1 text-lg font-semibold text-on-surface">
                {formatEuroFromCents(nextPayment.amount)} am{" "}
                {formatDemoDate(nextPayment.date)}
              </p>
              <p className="text-sm text-on-surface-variant">
                Privatkredit · Rate {nextPayment.installment} von 48
              </p>
            </div>
            <StatusPill tone="amber">In 14 Tagen</StatusPill>
          </div>
        </Panel>
      ) : null}

      <div className="grid gap-5 lg:grid-cols-5">
        <div className="space-y-2 lg:col-span-3">
          <SectionLabel>Meine Kredite</SectionLabel>
          {demoLoans.map((loan) => {
            const loanStatus = loanStatusMeta[loan.status];
            const selected = loan.id === selectedId;

            return (
              <button
                key={loan.id}
                type="button"
                onClick={() => setSelectedId(loan.id)}
                className={cn(
                  "glass-card flex w-full items-center justify-between gap-4 rounded-2xl p-5 text-left transition-colors",
                  selected ? "border-primary/30 bg-primary/[0.04]" : "hover:bg-surface-container",
                )}
              >
                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <p className="truncate font-semibold text-on-surface">
                      {loan.name}
                    </p>
                    <StatusPill tone={loanStatus.tone}>{loanStatus.label}</StatusPill>
                  </div>
                  <p className="mt-1 text-sm text-on-surface-variant">
                    {loan.termMonths} Monate · {loan.interestRate.toFixed(2)}% ·{" "}
                    {formatDemoDate(loan.createdAt)}
                  </p>
                </div>
                <div className="shrink-0 text-right">
                  <p className="font-bold text-on-surface">
                    {formatEuroFromCents(loan.amount)}
                  </p>
                  {loan.status === "ACTIVE" ? (
                    <p className="mt-1 text-xs text-sky-600">
                      Rest {formatEuroFromCents(loan.remainingAmount)}
                    </p>
                  ) : null}
                </div>
              </button>
            );
          })}
        </div>

        <div className="lg:col-span-2">
          <Panel className="lg:sticky lg:top-32">
            <div className="flex items-start justify-between gap-3">
              <div>
                <SectionLabel>Details</SectionLabel>
                <h3 className="font-headline-md text-headline-md mt-1 text-on-surface">
                  {selectedLoan.name}
                </h3>
              </div>
              <StatusPill tone={status.tone}>{status.label}</StatusPill>
            </div>

            <div className="mt-5 grid grid-cols-2 gap-4 text-sm">
              <div>
                <p className="text-on-surface-variant">Kreditbetrag</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {formatEuroFromCents(selectedLoan.amount)}
                </p>
              </div>
              <div>
                <p className="text-on-surface-variant">Monatliche Rate</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {formatEuroFromCents(selectedLoan.monthlyPayment)}
                </p>
              </div>
              <div>
                <p className="text-on-surface-variant">Zinssatz</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {selectedLoan.interestRate.toFixed(2)}% p.a.
                </p>
              </div>
              <div>
                <p className="text-on-surface-variant">Laufzeit</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {selectedLoan.termMonths} Monate
                </p>
              </div>
            </div>

            {selectedLoan.status !== "PENDING" ? (
              <div className="mt-5">
                <div className="flex items-center justify-between text-xs text-on-surface-variant">
                  <span>Getilgt</span>
                  <span>{progress}%</span>
                </div>
                <div className="mt-2 h-2 overflow-hidden rounded-full bg-surface-container-highest">
                  <div
                    className="h-full rounded-full bg-primary-container"
                    style={{ width: `${progress}%` }}
                  />
                </div>
                <p className="mt-2 text-xs text-on-surface-variant">
                  Restbetrag {formatEuroFromCents(selectedLoan.remainingAmount)}
                </p>
              </div>
            ) : (
              <DemoNotice className="mt-5" icon="schedule">
                Dein Antrag wird in der echten RBank von der Bank geprüft. In
                dieser Demo bleibt er einfach „beantragt“.
              </DemoNotice>
            )}

            {selectedLoan.id === "l1" ? (
              <div className="mt-6">
                <SectionLabel>Ratenplan</SectionLabel>
                <div className="mt-2 max-h-64 space-y-1 overflow-y-auto pr-1">
                  {demoLoanPayments.map((payment) => (
                    <div
                      key={payment.id}
                      className="flex items-center justify-between rounded-xl px-2 py-2 text-sm odd:bg-surface-container/50"
                    >
                      <div>
                        <p className="font-medium text-on-surface">
                          Rate {payment.installment}
                        </p>
                        <p className="text-xs text-on-surface-variant">
                          {formatDemoDate(payment.date)}
                        </p>
                      </div>
                      <div className="text-right">
                        <p className="font-semibold text-on-surface">
                          {formatEuroFromCents(payment.amount)}
                        </p>
                        <p
                          className={cn(
                            "text-[10px] font-bold uppercase tracking-wider",
                            payment.status === "PAID"
                              ? "text-emerald-600"
                              : "text-amber-600",
                          )}
                        >
                          {payment.status === "PAID" ? "Bezahlt" : "Geplant"}
                        </p>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            ) : null}

            <div className="mt-6 flex flex-col gap-2">
              {selectedLoan.status === "ACTIVE" ? (
                <DemoButton
                  variant="outline"
                  icon="payments"
                  onClick={() =>
                    block({
                      title: "Sondertilgung nicht möglich",
                      description:
                        "In der Demo werden keine Zahlungen gebucht. Eine Sondertilgung würde in der echten RBank dein RBank-Konto belasten.",
                      icon: "payments",
                    })
                  }
                >
                  Sondertilgung
                </DemoButton>
              ) : null}
              {selectedLoan.status === "PENDING" ? (
                <DemoButton
                  variant="danger"
                  icon="cancel"
                  onClick={() =>
                    block({
                      title: "Antrag bleibt bestehen",
                      description:
                        "In der Demo kannst du Kreditanträge nicht zurückziehen. Es wurde auch kein echter Antrag gestellt.",
                      icon: "cancel",
                    })
                  }
                >
                  Antrag zurückziehen
                </DemoButton>
              ) : null}
              {selectedLoan.status === "COMPLETED" ? (
                <p className="rounded-2xl bg-surface-container px-4 py-3 text-center text-sm text-on-surface-variant">
                  Dieser Kredit ist vollständig abbezahlt.
                </p>
              ) : null}
            </div>
          </Panel>
        </div>
      </div>
    </div>
  );
}

export function DemoLoanApply() {
  const navigate = useDemoNav();
  const { block } = useDemoFeedback();
  const [productId, setProductId] = useState(demoLoanProducts[0].id);
  const [amountInput, setAmountInput] = useState("5000");
  const [term, setTerm] = useState(48);
  const [step, setStep] = useState<"form" | "review">("form");
  const [error, setError] = useState("");

  const product =
    demoLoanProducts.find((entry) => entry.id === productId) ?? demoLoanProducts[0];
  const amountCents = Math.round(
    Number(amountInput.replace(/\./g, "").replace(",", ".")) * 100,
  );
  const safeAmount = Number.isFinite(amountCents) ? amountCents : 0;
  const rate = monthlyRate(safeAmount, product.interestRate, term);
  const total = rate * term;

  function selectProduct(next: DemoLoanProduct) {
    setProductId(next.id);
    setTerm(next.id === "pr2" ? 12 : 48);
    setAmountInput(
      next.id === "pr2" ? "1500" : next.id === "pr3" ? "12000" : "5000",
    );
    setError("");
    setStep("form");
  }

  function validate() {
    if (safeAmount < product.minAmount || safeAmount > product.maxAmount) {
      setError(
        `Bitte wähle einen Betrag zwischen ${formatEuroFromCents(
          product.minAmount,
        )} und ${formatEuroFromCents(product.maxAmount)}.`,
      );
      return false;
    }

    if (term < product.minTermMonths || term > product.maxTermMonths) {
      setError(
        `Bitte wähle eine Laufzeit zwischen ${product.minTermMonths} und ${product.maxTermMonths} Monaten.`,
      );
      return false;
    }

    setError("");
    return true;
  }

  if (step === "review") {
    return (
      <div className="mx-auto max-w-2xl space-y-5">
        <Panel className="space-y-4">
          <div>
            <SectionLabel>Prüfen</SectionLabel>
            <h3 className="font-headline-md text-headline-md mt-1 text-on-surface">
              Kreditantrag
            </h3>
            <p className="mt-2 text-sm text-on-surface-variant">
              In der echten RBank würdest du den Antrag jetzt verbindlich
              einreichen.
            </p>
          </div>

          <div className="divide-y divide-white/40 overflow-hidden rounded-2xl bg-white/50">
            <ReviewRow
              icon="request_quote"
              label="Produkt"
              value={product.name}
              onEdit={() => setStep("form")}
            />
            <ReviewRow
              icon="payments"
              label="Kreditbetrag"
              value={formatEuroFromCents(safeAmount)}
              onEdit={() => setStep("form")}
            />
            <ReviewRow
              icon="schedule"
              label="Laufzeit"
              value={`${term} Monate`}
              onEdit={() => setStep("form")}
            />
            <ReviewRow
              icon="percent"
              label="Zinssatz"
              value={`${product.interestRate.toFixed(2)}% p.a.`}
              onEdit={() => setStep("form")}
            />
          </div>

          <div className="rounded-2xl border border-primary/15 bg-primary/[0.04] p-4">
            <p className="text-xs text-on-surface-variant">
              Voraussichtliche monatliche Rate
            </p>
            <p className="font-display mt-1 text-3xl font-bold text-on-surface">
              {formatEuroFromCents(rate)}
            </p>
            <p className="mt-1 text-xs text-on-surface-variant">
              Gesamtbetrag {formatEuroFromCents(total)} · effektiver Zinssatz
              kann abweichen
            </p>
          </div>

          <div className="flex flex-col gap-3 sm:flex-row">
            <DemoButton
              variant="outline"
              className="sm:flex-1"
              onClick={() => setStep("form")}
            >
              Angaben ändern
            </DemoButton>
            <DemoButton
              className="sm:flex-[2]"
              onClick={() =>
                block({
                  title: "Kreditantrag nicht übermittelt",
                  description:
                    "Das ist eine Demo. Es wurde kein Kreditantrag gestellt und keine Bonitätsprüfung durchgeführt.",
                  icon: "request_quote",
                })
              }
            >
              Kredit beantragen
            </DemoButton>
          </div>
        </Panel>
      </div>
    );
  }

  return (
    <div className="grid gap-5 lg:grid-cols-12">
      <Panel className="space-y-3 lg:col-span-5">
        <SectionLabel>Produkte</SectionLabel>
        {demoLoanProducts.map((entry) => {
          const selected = entry.id === product.id;

          return (
            <button
              key={entry.id}
              type="button"
              onClick={() => selectProduct(entry)}
              className={cn(
                "w-full rounded-2xl border p-4 text-left transition-all",
                selected
                  ? "border-primary/30 bg-primary/[0.06]"
                  : "border-transparent bg-surface-container/60 hover:bg-surface-container",
              )}
            >
              <div className="flex items-center justify-between gap-2">
                <p className="font-semibold text-on-surface">{entry.name}</p>
                <span className="text-sm font-bold text-primary">
                  {entry.interestRate.toFixed(2)}%
                </span>
              </div>
              <p className="mt-1 text-xs text-on-surface-variant">
                {entry.description}
              </p>
              <div className="mt-3 flex flex-wrap gap-x-4 gap-y-1 text-xs text-on-surface-variant">
                <span>
                  {formatEuroFromCents(entry.minAmount)} –{" "}
                  {formatEuroFromCents(entry.maxAmount)}
                </span>
                <span>
                  {entry.minTermMonths}–{entry.maxTermMonths} Monate
                </span>
              </div>
            </button>
          );
        })}
      </Panel>

      <Panel className="space-y-5 lg:col-span-7">
        <div>
          <SectionLabel>Antrag</SectionLabel>
          <h3 className="font-headline-md text-headline-md mt-1 text-on-surface">
            {product.name}
          </h3>
          <p className="mt-2 text-sm text-on-surface-variant">
            {product.description}
          </p>
        </div>

        <div className="grid gap-4 sm:grid-cols-2">
          <div>
            <label className="text-sm font-semibold text-on-surface">
              Kreditbetrag (EUR)
            </label>
            <input
              type="number"
              inputMode="numeric"
              value={amountInput}
              onChange={(event) => {
                setAmountInput(event.target.value);
                setError("");
              }}
              className="mt-2 w-full rounded-2xl border border-white/50 bg-white/70 p-4 text-on-surface outline-none focus:ring-2 focus:ring-primary"
            />
            <p className="mt-1 text-xs text-on-surface-variant">
              {formatEuroFromCents(product.minAmount)} –{" "}
              {formatEuroFromCents(product.maxAmount)}
            </p>
          </div>

          <div>
            <label className="text-sm font-semibold text-on-surface">
              Laufzeit
            </label>
            <div className="mt-2 rounded-2xl border border-white/50 bg-white/70 p-4">
              <div className="flex items-center justify-between">
                <span className="font-semibold text-on-surface">{term} Monate</span>
                <span className="text-xs text-on-surface-variant">
                  {product.minTermMonths}–{product.maxTermMonths}
                </span>
              </div>
              <input
                type="range"
                min={product.minTermMonths}
                max={product.maxTermMonths}
                step={1}
                value={term}
                onChange={(event) => {
                  setTerm(Number(event.target.value));
                  setError("");
                }}
                className="mt-3 w-full accent-primary"
              />
            </div>
          </div>
        </div>

        <div className="rounded-2xl border border-primary/15 bg-primary/[0.04] p-5">
          <p className="text-xs text-on-surface-variant">
            Voraussichtliche monatliche Rate
          </p>
          <p className="font-display mt-1 text-4xl font-bold text-on-surface">
            {formatEuroFromCents(rate)}
          </p>
          <div className="mt-3 flex flex-wrap gap-x-6 gap-y-1 text-xs text-on-surface-variant">
            <span>
              Zinssatz {product.interestRate.toFixed(2)}% p.a.
            </span>
            <span>Gesamtbetrag {formatEuroFromCents(total)}</span>
            <span>
              Bearbeitungsgebühr{" "}
              {product.oneTimeFeeCents
                ? formatEuroFromCents(product.oneTimeFeeCents)
                : "0,00 €"}
            </span>
          </div>
        </div>

        {error ? <p className="text-sm text-error">{error}</p> : null}

        <div className="flex flex-col gap-3 sm:flex-row">
          <DemoButton
            variant="outline"
            className="sm:flex-1"
            onClick={() => navigate("loans")}
          >
            Abbrechen
          </DemoButton>
          <DemoButton
            className="sm:flex-[2]"
            onClick={() => {
              if (validate()) setStep("review");
            }}
          >
            Weiter zur Prüfung
          </DemoButton>
        </div>

        <DemoNotice icon="info">
          In der Demo wird keine Bonitätsprüfung durchgeführt und kein Kredit
          ausgezahlt.
        </DemoNotice>
      </Panel>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Festgeld                                                            */
/* ------------------------------------------------------------------ */

export function DemoFestgeld() {
  const { block } = useDemoFeedback();
  const total = demoFestgeldAccounts
    .filter((account) => account.status !== "PAID_OUT")
    .reduce((sum, account) => sum + account.amount, 0);
  const activeCount = demoFestgeldAccounts.filter(
    (account) => account.status === "ACTIVE",
  ).length;

  return (
    <div className="space-y-6">
      <section className="glass-card mesh-gradient relative overflow-hidden rounded-[28px] p-6 sm:p-8">
        <div className="pointer-events-none absolute -right-16 -top-16 h-48 w-48 rounded-full bg-violet-200/30 blur-3xl" />
        <div className="relative flex flex-wrap items-start justify-between gap-4">
          <div>
            <SectionLabel>Festgeld gesamt</SectionLabel>
            <p className="font-display mt-2 text-4xl font-bold tracking-tight text-on-surface sm:text-5xl">
              {formatEuroFromCents(total)}
            </p>
            <div className="mt-5 flex gap-8 text-sm">
              <div>
                <p className="text-on-surface-variant">Aktive Konten</p>
                <p className="mt-1 font-semibold text-on-surface">{activeCount}</p>
              </div>
              <div>
                <p className="text-on-surface-variant">Gesamt</p>
                <p className="mt-1 font-semibold text-on-surface">
                  {demoFestgeldAccounts.length}
                </p>
              </div>
            </div>
          </div>
          <DemoButton
            icon="add"
            onClick={() =>
              block({
                title: "Festgeld nicht eröffnet",
                description:
                  "Das ist eine Demo. Es wird kein Festgeldkonto angelegt und kein Geld angelegt.",
                icon: "savings",
              })
            }
          >
            Festgeld anlegen
          </DemoButton>
        </div>
      </section>

      <div className="space-y-3">
        <SectionLabel>Konten</SectionLabel>
        {demoFestgeldAccounts.map((account) => {
          const interest = festivalInterestCents(account);
          const progress = festivalProgress(account);
          const unlocked = account.status === "UNLOCKED";

          return (
            <Panel key={account.id}>
              <div className="flex flex-wrap items-start justify-between gap-4">
                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <p className="font-semibold text-on-surface">{account.label}</p>
                    <StatusPill tone={unlocked ? "emerald" : "violet"}>
                      {unlocked ? "Verfügbar" : "Aktiv"}
                    </StatusPill>
                  </div>
                  <p className="mt-1 text-sm text-on-surface-variant">
                    {formatDemoDate(account.startDate)} –{" "}
                    {formatDemoDate(account.endDate)} ·{" "}
                    {account.interestRate.toFixed(2)}%
                  </p>
                  <div className="mt-4 h-2 max-w-md overflow-hidden rounded-full bg-surface-container-highest">
                    <div
                      className={cn(
                        "h-full rounded-full",
                        unlocked ? "bg-emerald-400" : "bg-primary-container",
                      )}
                      style={{ width: `${Math.round(progress * 100)}%` }}
                    />
                  </div>
                  <p className="mt-1 text-xs text-on-surface-variant">
                    {unlocked
                      ? "Laufzeit beendet – Auszahlung möglich"
                      : `${Math.round(progress * 100)}% der Laufzeit erreicht`}
                  </p>
                </div>

                <div className="shrink-0 text-right">
                  <p className="font-display text-2xl font-bold text-on-surface">
                    {formatEuroFromCents(account.amount)}
                  </p>
                  <p className="mt-1 text-xs text-violet-600">
                    +{formatEuroFromCents(interest)} Zins
                  </p>
                  {unlocked ? (
                    <DemoButton
                      variant="outline"
                      size="sm"
                      className="mt-3"
                      icon="paid"
                      onClick={() =>
                        block({
                          title: "Auszahlung nicht möglich",
                          description:
                            "In der Demo wird kein Festgeld ausgezahlt. Es wurde auch kein echtes Guthaben bewegt.",
                          icon: "paid",
                        })
                      }
                    >
                      Auszahlen
                    </DemoButton>
                  ) : (
                    <p className="mt-3 inline-flex items-center gap-1 rounded-full bg-surface-container px-3 py-1 text-xs text-on-surface-variant">
                      <span className="material-symbols-outlined text-sm">
                        lock_clock
                      </span>
                      bis {formatDemoDate(account.endDate)}
                    </p>
                  )}
                </div>
              </div>
            </Panel>
          );
        })}
      </div>

      <DemoNotice icon="info">
        Festgeld ist eine Beispielanlage mit fester Laufzeit. In der Demo werden
        keine Konten eröffnet oder ausgezahlt.
      </DemoNotice>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Karte                                                               */
/* ------------------------------------------------------------------ */

export function DemoCard() {
  const { block } = useDemoFeedback();

  function showUnavailable() {
    block({
      title: "Karte in der Demo nicht verfügbar",
      description:
        "Kartendaten, Aktivierung und Apple Wallet sind in dieser Demo bewusst deaktiviert. In der echten RBank würdest du hier deine Family Card verwalten.",
      icon: "credit_card",
    });
  }

  return (
    <div className="mx-auto max-w-2xl space-y-6">
      <Panel className="relative overflow-hidden py-10">
        <div className="relative mx-auto w-full max-w-sm">
          <div className="metal-card-bg aspect-[1.586] select-none rounded-3xl p-6 opacity-60 blur-[3px]">
            <div className="flex items-start justify-between">
              <div>
                <p className="text-xs font-bold uppercase tracking-[0.3em] text-white/80">
                  RBank
                </p>
                <p className="mt-1 text-sm font-semibold text-white">
                  Family Card
                </p>
              </div>
              <span className="material-symbols-outlined text-3xl text-white/90">
                contactless
              </span>
            </div>
            <div className="mt-10 h-8 w-11 rounded-md bg-gradient-to-br from-yellow-200 to-yellow-500" />
            <p className="mt-5 font-mono text-lg tracking-[0.25em] text-white">
              •••• •••• •••• 4821
            </p>
            <div className="mt-4 flex items-end justify-between">
              <p className="text-xs font-semibold uppercase tracking-widest text-white">
                Max Mustermann
              </p>
              <p className="text-xs font-semibold text-white/80">09/29</p>
            </div>
          </div>

          <div className="absolute inset-0 flex flex-col items-center justify-center rounded-3xl border border-white/50 bg-white/40 backdrop-blur-md">
            <div className="flex h-14 w-14 items-center justify-center rounded-full bg-primary-container text-white shadow-lg">
              <span className="material-symbols-outlined text-2xl">lock</span>
            </div>
            <p className="mt-4 text-sm font-bold text-on-surface">
              In der Demo nicht verfügbar
            </p>
            <p className="mt-1 max-w-[240px] text-center text-xs text-on-surface-variant">
              Kartendaten sind aus Sicherheitsgründen ausgeblendet.
            </p>
          </div>
        </div>

        <div className="relative mx-auto mt-8 max-w-md text-center">
          <h2 className="font-headline-md text-headline-md text-on-surface">
            Karte & Apple Wallet
          </h2>
          <p className="mt-2 text-sm leading-relaxed text-on-surface-variant">
            Diese Demo zeigt keine Kartennummern, PINs oder Wallet-Pässe. Die
            echte RBank Family Card bleibt damit vollständig geschützt.
          </p>
          <div className="mt-5 flex flex-col justify-center gap-2 sm:flex-row">
            <DemoButton
              variant="outline"
              icon="credit_card"
              onClick={showUnavailable}
            >
              Karte aktivieren
            </DemoButton>
            <DemoButton
              variant="outline"
              icon="account_balance_wallet"
              onClick={showUnavailable}
            >
              Zu Apple Wallet
            </DemoButton>
          </div>
        </div>
      </Panel>

      <div className="grid gap-3 sm:grid-cols-3">
        {[
          {
            icon: "visibility_off",
            title: "Ausgeblendet",
            text: "Keine Kartennummer, kein PIN und keine Wallet-Daten in der Demo.",
          },
          {
            icon: "verified_user",
            title: "Sicher",
            text: "Echte Kartendaten werden nur nach Anmeldung in der RBank-App gezeigt.",
          },
          {
            icon: "info",
            title: "Nur Vorschau",
            text: "Aktivierung und Kartenzahlungen sind in der Demo deaktiviert.",
          },
        ].map((item) => (
          <Panel key={item.title}>
            <span className="material-symbols-outlined text-xl text-primary">
              {item.icon}
            </span>
            <p className="mt-2 text-sm font-semibold text-on-surface">
              {item.title}
            </p>
            <p className="mt-1 text-xs leading-relaxed text-on-surface-variant">
              {item.text}
            </p>
          </Panel>
        ))}
      </div>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Händler                                                             */
/* ------------------------------------------------------------------ */

export function DemoMerchants() {
  const { block } = useDemoFeedback();
  const [selectedId, setSelectedId] = useState(demoMerchants[0].id);
  const selected =
    demoMerchants.find((merchant) => merchant.id === selectedId) ?? demoMerchants[0];

  return (
    <div className="space-y-5">
      <DemoNotice icon="lock">
        Händlerzahlungen sind in der Demo schreibgeschützt. Rückerstattungen und
        Auszahlungen werden nicht ausgeführt.
      </DemoNotice>

      <div className="grid gap-4 sm:grid-cols-2">
        {demoMerchants.map((merchant) => (
          <button
            key={merchant.id}
            type="button"
            onClick={() => setSelectedId(merchant.id)}
            className={cn(
              "glass-card rounded-2xl p-5 text-left transition-all",
              selected.id === merchant.id
                ? "border-primary/30 bg-primary/[0.05]"
                : "hover:bg-surface-container",
            )}
          >
            <div className="flex items-center gap-3">
              <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-primary-container text-sm font-bold text-white">
                {initials(merchant.name)}
              </span>
              <div className="min-w-0">
                <p className="truncate font-semibold text-on-surface">
                  {merchant.name}
                </p>
                <p className="font-mono text-[11px] text-on-surface-variant">
                  {merchant.merchantId}
                </p>
              </div>
            </div>
            <p className="font-display mt-4 text-2xl font-bold text-on-surface">
              {formatEuroFromCents(merchant.totalVolumeCents)}
            </p>
            <p className="text-xs text-on-surface-variant">Gesamtvolumen</p>
            <div className="mt-2 flex gap-4 text-xs text-on-surface-variant">
              <span>Heute: {formatEuroFromCents(merchant.volumeTodayCents)}</span>
              <span>Monat: {formatEuroFromCents(merchant.volumeMonthCents)}</span>
            </div>
          </button>
        ))}
      </div>

      <Panel className="overflow-hidden p-0">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-white/40 px-5 py-4">
          <div>
            <SectionLabel>Zahlungen</SectionLabel>
            <h3 className="font-headline-md text-headline-md mt-1 text-on-surface">
              {selected.name}
            </h3>
          </div>
          <StatusPill tone="slate">
            <span className="material-symbols-outlined text-sm">lock</span>
            Schreibgeschützt
          </StatusPill>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full min-w-[620px] text-sm">
            <thead>
              <tr className="border-b border-white/40 text-left text-[11px] uppercase tracking-wider text-on-surface-variant">
                <th className="px-5 py-3 font-semibold">Status</th>
                <th className="px-5 py-3 font-semibold">Beschreibung</th>
                <th className="px-5 py-3 font-semibold">Betrag</th>
                <th className="px-5 py-3 font-semibold">Kunde</th>
                <th className="px-5 py-3 font-semibold">Datum</th>
                <th className="px-5 py-3 font-semibold">Aktion</th>
              </tr>
            </thead>
            <tbody>
              {selected.sessions.map((session) => (
                <tr key={session.token} className="border-b border-white/30 last:border-0">
                  <td className="px-5 py-4">
                    <SessionStatus status={session.status} />
                  </td>
                  <td className="px-5 py-4 font-medium text-on-surface">
                    {session.description}
                  </td>
                  <td className="px-5 py-4 font-semibold text-on-surface">
                    {formatEuroFromCents(session.amount)}
                  </td>
                  <td className="px-5 py-4 text-on-surface-variant">
                    {session.customerName ?? "—"}
                  </td>
                  <td className="px-5 py-4 text-on-surface-variant">
                    {formatDemoDate(session.date)}
                  </td>
                  <td className="px-5 py-4">
                    {session.status === "COMPLETED" ? (
                      <button
                        type="button"
                        onClick={() =>
                          block({
                            title: "Rückerstattung nicht ausgeführt",
                            description:
                              "In der Demo wird kein Geld zurückerstattet. Der Zahlungseingang bleibt unverändert.",
                            icon: "assignment_return",
                          })
                        }
                        className="rounded-full bg-surface-container px-3 py-1.5 text-xs font-semibold text-on-surface transition-colors hover:bg-surface-container-high"
                      >
                        Rückerstatten
                      </button>
                    ) : (
                      <span className="text-xs text-on-surface-variant/60">—</span>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </Panel>

      <div className="grid gap-3 sm:grid-cols-2">
        <Panel>
          <SectionLabel>API & Webhook</SectionLabel>
          <p className="mt-2 text-sm text-on-surface-variant">
            Zugangsdaten und Webhook-Secrets werden in der Demo nicht angezeigt.
          </p>
          <DemoButton
            variant="outline"
            size="sm"
            className="mt-3"
            icon="key"
            onClick={() =>
              block({
                title: "Zugangsdaten ausgeblendet",
                description:
                  "Merchant-IDs und Secrets sind in dieser Demo absichtlich nicht verfügbar.",
                icon: "key",
              })
            }
          >
            Zugangsdaten anzeigen
          </DemoButton>
        </Panel>
        <Panel>
          <SectionLabel>Auszahlung</SectionLabel>
          <p className="mt-2 text-sm text-on-surface-variant">
            Guthaben aus Händlerzahlungen auf dein Girokonto auszahlen.
          </p>
          <DemoButton
            variant="outline"
            size="sm"
            className="mt-3"
            icon="paid"
            onClick={() =>
              block({
                title: "Auszahlung nicht möglich",
                description:
                  "In der Demo werden keine Händler-Auszahlungen gebucht.",
                icon: "paid",
              })
            }
          >
            Auszahlung anfordern
          </DemoButton>
        </Panel>
      </div>
    </div>
  );
}

function SessionStatus({
  status,
}: {
  status: "COMPLETED" | "PENDING" | "REFUNDED" | "CANCELLED";
}) {
  const map = {
    COMPLETED: { label: "Bezahlt", tone: "emerald" as const },
    PENDING: { label: "Offen", tone: "amber" as const },
    REFUNDED: { label: "Erstattet", tone: "sky" as const },
    CANCELLED: { label: "Storniert", tone: "slate" as const },
  };
  const meta = map[status];

  return <StatusPill tone={meta.tone}>{meta.label}</StatusPill>;
}

/* ------------------------------------------------------------------ */
/* Spendenboxen                                                        */
/* ------------------------------------------------------------------ */

export function DemoDonationBoxes() {
  const { block, toast } = useDemoFeedback();
  const [name, setName] = useState("");
  const ownBoxes = demoDonationBoxes.filter(
    (box) => box.ownerCustomerId === demoCustomer.customerId,
  );
  const networkBoxes = demoDonationBoxes.filter(
    (box) => box.ownerCustomerId !== demoCustomer.customerId,
  );

  async function copyLink(slug: string) {
    const link = `https://rbank.demo/spendenbox/${slug}`;

    try {
      await navigator.clipboard.writeText(link);
      toast("Demo-Spendenlink kopiert");
    } catch {
      toast("Demo-Link: rbank.demo/spendenbox/" + slug);
    }
  }

  return (
    <div className="space-y-6">
      <Panel className="space-y-4">
        <div>
          <SectionLabel>Neu erstellen</SectionLabel>
          <h3 className="font-headline-md text-headline-md mt-1 text-on-surface">
            Neue Spendenbox
          </h3>
          <p className="mt-2 text-sm text-on-surface-variant">
            Name eingeben, Link erzeugen und direkt teilen.
          </p>
        </div>
        <div className="flex flex-col gap-2 sm:flex-row">
          <input
            value={name}
            onChange={(event) => setName(event.target.value)}
            placeholder="z. B. Klassenfahrt 2026"
            className="w-full rounded-2xl border border-white/50 bg-white/70 p-4 text-on-surface outline-none placeholder:text-on-surface-variant/70 focus:ring-2 focus:ring-primary"
          />
          <DemoButton
            size="lg"
            icon="add"
            onClick={() => {
              if (!name.trim()) {
                toast("Bitte gib zuerst einen Namen ein.");
                return;
              }

              block({
                title: "Spendenbox nicht erstellt",
                description:
                  "Das ist eine Demo. Es wurde keine Spendenbox angelegt und kein Link veröffentlicht.",
                icon: "volunteer_activism",
              });
            }}
          >
            Spendenbox erstellen
          </DemoButton>
        </div>
      </Panel>

      <section className="space-y-3">
        <SectionLabel>Deine Boxen</SectionLabel>
        {ownBoxes.map((box) => (
          <DonationBoxCard
            key={box.id}
            box={box}
            onCopy={() => copyLink(box.slug)}
            onOpen={() =>
              block({
                title: "Spendenseite nicht erreichbar",
                description:
                  "Die öffentliche Spendenbox ist in dieser Demo nicht verlinkt. In der echten RBank würdest du hier die Spendenseite öffnen.",
                icon: "open_in_new",
              })
            }
          />
        ))}
      </section>

      <section className="space-y-3">
        <SectionLabel>Im Netzwerk</SectionLabel>
        {networkBoxes.map((box) => (
          <DonationBoxCard
            key={box.id}
            box={box}
            onCopy={() => copyLink(box.slug)}
            onOpen={() =>
              block({
                title: "Spendenseite nicht erreichbar",
                description:
                  "Die öffentliche Spendenbox ist in dieser Demo nicht verlinkt.",
                icon: "open_in_new",
              })
            }
          />
        ))}
      </section>

      <DemoNotice icon="info">
        Spendenboxen sind in der Demo schreibgeschützt. Es werden keine Spenden
        angenommen oder ausgezahlt.
      </DemoNotice>
    </div>
  );
}

function DonationBoxCard({
  box,
  onCopy,
  onOpen,
}: {
  box: {
    name: string;
    slug: string;
    ownerName: string;
    ownerCustomerId: string;
    createdAt: string;
    collectedCents: number;
    donorCount: number;
  };
  onCopy: () => void;
  onOpen: () => void;
}) {
  return (
    <Panel>
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-center gap-2">
            <p className="font-semibold text-on-surface">{box.name}</p>
            {box.ownerCustomerId === demoCustomer.customerId ? (
              <StatusPill tone="emerald">Eigene</StatusPill>
            ) : null}
          </div>
          <p className="mt-1 text-sm text-on-surface-variant">
            von {box.ownerName} · #{box.ownerCustomerId}
          </p>
          <p className="mt-3 text-sm text-on-surface">
            <span className="font-bold">
              {formatEuroFromCents(box.collectedCents)}
            </span>{" "}
            <span className="text-on-surface-variant">
              von {box.donorCount} Unterstützern
            </span>
          </p>
          <p className="mt-1 truncate font-mono text-[11px] text-primary">
            rbank.demo/spendenbox/{box.slug}
          </p>
        </div>
        <div className="flex shrink-0 gap-2">
          <IconButton
            icon="content_copy"
            label="Demo-Link kopieren"
            onClick={onCopy}
          />
          <IconButton icon="open_in_new" label="Spendenbox öffnen" onClick={onOpen} />
        </div>
      </div>
    </Panel>
  );
}

/* ------------------------------------------------------------------ */
/* Einstellungen                                                       */
/* ------------------------------------------------------------------ */

export function DemoSettings() {
  const { block, toast } = useDemoFeedback();
  const [showDonationBoxes, setShowDonationBoxes] = useState(true);

  return (
    <div className="mx-auto max-w-3xl space-y-5">
      <Panel>
        <div className="flex items-center gap-4">
          <div className="flex h-16 w-16 items-center justify-center rounded-2xl bg-gradient-to-br from-primary-container to-secondary-container text-xl font-bold text-white">
            {initials(demoCustomer.displayName)}
          </div>
          <div className="min-w-0">
            <h3 className="font-headline-md text-headline-md text-on-surface">
              {demoCustomer.displayName}
            </h3>
            <p className="text-sm text-on-surface-variant">
              {demoCustomer.email}
            </p>
            <p className="font-mono text-xs text-on-surface-variant">
              Kundennummer {demoCustomer.customerId}
            </p>
          </div>
          <StatusPill tone="sky" className="ml-auto">
            Demo
          </StatusPill>
        </div>

        <div className="mt-5 grid gap-4 sm:grid-cols-2">
          <div>
            <p className="text-xs text-on-surface-variant">IBAN</p>
            <p className="mt-1 font-mono text-sm text-on-surface">
              {demoCustomer.iban}
            </p>
          </div>
          <div>
            <p className="text-xs text-on-surface-variant">Kunde seit</p>
            <p className="mt-1 text-sm text-on-surface">
              {formatDemoDate(demoCustomer.memberSince)}
            </p>
          </div>
          <div>
            <p className="text-xs text-on-surface-variant">Telefon</p>
            <p className="mt-1 text-sm text-on-surface">{demoCustomer.phone}</p>
          </div>
          <div>
            <p className="text-xs text-on-surface-variant">Kontotyp</p>
            <p className="mt-1 text-sm text-on-surface">Girokonto · EUR</p>
          </div>
        </div>
      </Panel>

      <Panel className="space-y-4">
        <SectionLabel>Sicherheit</SectionLabel>
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl bg-surface-container/60 px-4 py-3">
          <div>
            <p className="text-sm font-semibold text-on-surface">
              4-stellige Zahlungs-PIN
            </p>
            <p className="text-xs text-on-surface-variant">{demoCustomer.pinHint}</p>
          </div>
          <DemoButton
            variant="outline"
            size="sm"
            icon="pin"
            onClick={() =>
              block({
                title: "PIN nicht geändert",
                description:
                  "In der Demo wird keine PIN gespeichert oder geändert. Verwende niemals deine echte PIN in einer Demo.",
                icon: "pin",
              })
            }
          >
            PIN ändern
          </DemoButton>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl bg-surface-container/60 px-4 py-3">
          <div>
            <p className="text-sm font-semibold text-on-surface">
              E-Mail-Adresse
            </p>
            <p className="text-xs text-on-surface-variant">
              {demoCustomer.email}
            </p>
          </div>
          <DemoButton
            variant="outline"
            size="sm"
            icon="edit"
            onClick={() =>
              block({
                title: "Profil nicht verändert",
                description:
                  "In der Demo kannst du deine Kontaktdaten nicht ändern.",
                icon: "edit",
              })
            }
          >
            Ändern
          </DemoButton>
        </div>

        <div className="flex items-center justify-between gap-3 rounded-2xl bg-surface-container/60 px-4 py-3">
          <div>
            <p className="text-sm font-semibold text-on-surface">
              Spendenboxen im Menü
            </p>
            <p className="text-xs text-on-surface-variant">
              Nur lokal in der Demo umgeschaltet.
            </p>
          </div>
          <button
            type="button"
            role="switch"
            aria-checked={showDonationBoxes}
            onClick={() => {
              setShowDonationBoxes((current) => !current);
              toast("Demo-Einstellung lokal umgeschaltet");
            }}
            className={cn(
              "relative h-7 w-12 rounded-full transition-colors",
              showDonationBoxes ? "bg-primary-container" : "bg-surface-container-highest",
            )}
          >
            <span
              className={cn(
                "absolute top-1 h-5 w-5 rounded-full bg-white shadow transition-all",
                showDonationBoxes ? "left-6" : "left-1",
              )}
            />
          </button>
        </div>
      </Panel>

      <Panel className="space-y-3">
        <SectionLabel>Sitzung</SectionLabel>
        <div className="flex items-center gap-3 rounded-2xl bg-surface-container/60 px-4 py-3">
          <span className="material-symbols-outlined text-primary">
            devices
          </span>
          <div>
            <p className="text-sm font-semibold text-on-surface">
              Aktuelle Demo-Sitzung
            </p>
            <p className="text-xs text-on-surface-variant">
              Chrome · Linux · nur im Browser
            </p>
          </div>
        </div>
        <DemoButton
          variant="danger"
          icon="logout"
          className="w-full"
          onClick={() =>
            block({
              title: "Abmeldung ist deaktiviert",
              description:
                "Das ist eine Demo ohne echte Anmeldung. Du kannst die Seite jederzeit einfach schließen.",
              icon: "logout",
            })
          }
        >
          Abmelden
        </DemoButton>
      </Panel>

      <DemoNotice icon="info">
        Alle Angaben auf dieser Seite sind Beispieldaten. Es werden keine
        persönlichen Daten gespeichert.
      </DemoNotice>
    </div>
  );
}
