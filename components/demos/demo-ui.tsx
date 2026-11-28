"use client";

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ButtonHTMLAttributes,
  type ReactNode,
} from "react";
import { cn } from "@/lib/utils";
import type { DemoTransactionSource } from "@/components/demos/demo-data";

/* ------------------------------------------------------------------ */
/* Navigation context                                                  */
/* ------------------------------------------------------------------ */

export type DemoCustomerView =
  | "overview"
  | "transfer"
  | "receive"
  | "transactions"
  | "loans"
  | "loan-apply"
  | "festgeld"
  | "card"
  | "merchants"
  | "donations"
  | "settings";

const DemoNavContext = createContext<(view: DemoCustomerView) => void>(() => {});

export function DemoNavProvider({
  onNavigate,
  children,
}: {
  onNavigate: (view: DemoCustomerView) => void;
  children: ReactNode;
}) {
  return (
    <DemoNavContext.Provider value={onNavigate}>
      {children}
    </DemoNavContext.Provider>
  );
}

export function useDemoNav() {
  return useContext(DemoNavContext);
}

/* ------------------------------------------------------------------ */
/* Feedback: blocked-action dialog + toast                             */
/* ------------------------------------------------------------------ */

type BlockMessage = {
  title: string;
  description: string;
  icon?: string;
};

type FeedbackApi = {
  block: (message: BlockMessage) => void;
  toast: (message: string) => void;
};

const FeedbackContext = createContext<FeedbackApi | null>(null);

export function useDemoFeedback() {
  const context = useContext(FeedbackContext);

  if (!context) {
    throw new Error("useDemoFeedback must be used inside DemoFeedbackProvider");
  }

  return context;
}

export function DemoFeedbackProvider({ children }: { children: ReactNode }) {
  const [message, setMessage] = useState<BlockMessage | null>(null);
  const [toastMessage, setToastMessage] = useState<string | null>(null);

  const block = useCallback((next: BlockMessage) => {
    setMessage(next);
  }, []);

  const toast = useCallback((next: string) => {
    setToastMessage(next);
  }, []);

  const api = useMemo(() => ({ block, toast }), [block, toast]);

  useEffect(() => {
    if (!toastMessage) return;

    const timeout = window.setTimeout(() => setToastMessage(null), 2800);
    return () => window.clearTimeout(timeout);
  }, [toastMessage]);

  useEffect(() => {
    if (!message) return;

    function onKeyDown(event: KeyboardEvent) {
      if (event.key === "Escape") setMessage(null);
    }

    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [message]);

  return (
    <FeedbackContext.Provider value={api}>
      {children}

      {message ? (
        <div
          className="fixed inset-0 z-[100] flex items-center justify-center bg-primary/25 p-4 backdrop-blur-sm"
          role="dialog"
          aria-modal="true"
          aria-label={message.title}
          onClick={() => setMessage(null)}
        >
          <div
            className="glass-card-raised w-full max-w-md rounded-3xl p-6 text-center shadow-2xl"
            onClick={(event) => event.stopPropagation()}
          >
            <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-full bg-primary-container text-white shadow-lg shadow-primary-container/25">
              <span className="material-symbols-outlined text-2xl">
                {message.icon ?? "lock"}
              </span>
            </div>
            <p className="font-label-sm text-label-sm mt-5 text-primary">
              Demo-Modus
            </p>
            <h2 className="font-headline-md text-headline-md mt-2 text-on-surface">
              {message.title}
            </h2>
            <p className="mt-3 text-sm leading-relaxed text-on-surface-variant">
              {message.description}
            </p>
            <div className="mt-6 flex flex-col gap-2">
              <DemoButton onClick={() => setMessage(null)}>Verstanden</DemoButton>
              <p className="text-[11px] text-on-surface-variant/70">
                Es wurden keine echten Daten verändert.
              </p>
            </div>
          </div>
        </div>
      ) : null}

      {toastMessage ? (
        <div className="pointer-events-none fixed bottom-24 left-1/2 z-[110] w-max max-w-[90vw] -translate-x-1/2 rounded-full bg-primary px-5 py-3 text-sm font-semibold text-white shadow-xl md:bottom-8">
          {toastMessage}
        </div>
      ) : null}
    </FeedbackContext.Provider>
  );
}

/* ------------------------------------------------------------------ */
/* Basic building blocks                                               */
/* ------------------------------------------------------------------ */

type DemoButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: "primary" | "outline" | "subtle" | "danger" | "ghost";
  size?: "sm" | "md" | "lg";
  icon?: string;
  iconRight?: string;
};

export function DemoButton({
  children,
  className,
  variant = "primary",
  size = "md",
  icon,
  iconRight,
  type = "button",
  ...props
}: DemoButtonProps) {
  return (
    <button
      type={type}
      className={cn(
        "inline-flex items-center justify-center gap-2 rounded-full font-semibold transition-all disabled:pointer-events-none disabled:opacity-40",
        variant === "primary" &&
          "bg-primary-container text-white glow-effect hover:opacity-90 active:scale-[0.98]",
        variant === "outline" &&
          "glass-card text-on-surface hover:bg-surface-container active:scale-[0.98]",
        variant === "subtle" &&
          "bg-surface-container text-on-surface hover:bg-surface-container-high active:scale-[0.98]",
        variant === "danger" &&
          "border border-error/20 bg-error-container/40 text-error hover:bg-error-container/70 active:scale-[0.98]",
        variant === "ghost" &&
          "text-on-surface-variant hover:bg-surface-container hover:text-on-surface",
        size === "sm" && "h-9 px-3.5 text-xs",
        size === "md" && "h-11 px-5 text-sm",
        size === "lg" && "h-12 px-6 text-sm",
        className,
      )}
      {...props}
    >
      {icon ? (
        <span className="material-symbols-outlined text-[18px]">{icon}</span>
      ) : null}
      {children}
      {iconRight ? (
        <span className="material-symbols-outlined text-[18px]">{iconRight}</span>
      ) : null}
    </button>
  );
}

export function IconButton({
  icon,
  label,
  onClick,
  className,
  disabled,
}: {
  icon: string;
  label: string;
  onClick?: () => void;
  className?: string;
  disabled?: boolean;
}) {
  return (
    <button
      type="button"
      aria-label={label}
      title={label}
      disabled={disabled}
      onClick={onClick}
      className={cn(
        "glass-card flex h-10 w-10 shrink-0 items-center justify-center rounded-full text-on-surface-variant transition-all hover:text-primary active:scale-95 disabled:pointer-events-none disabled:opacity-40",
        className,
      )}
    >
      <span className="material-symbols-outlined text-xl">{icon}</span>
    </button>
  );
}

export function Panel({
  children,
  className,
}: {
  children: ReactNode;
  className?: string;
}) {
  return (
    <div className={cn("glass-card rounded-2xl p-5", className)}>{children}</div>
  );
}

export function SectionLabel({ children }: { children: ReactNode }) {
  return (
    <p className="font-label-sm text-label-sm text-on-surface-variant">
      {children}
    </p>
  );
}

type Tone = "emerald" | "sky" | "amber" | "rose" | "slate" | "violet";

const toneClasses: Record<Tone, string> = {
  emerald: "bg-emerald-100 text-emerald-700",
  sky: "bg-sky-100 text-sky-700",
  amber: "bg-amber-100 text-amber-700",
  rose: "bg-rose-100 text-rose-700",
  slate: "bg-slate-100 text-slate-600",
  violet: "bg-violet-100 text-violet-700",
};

export function StatusPill({
  tone = "slate",
  children,
  className,
}: {
  tone?: Tone;
  children: ReactNode;
  className?: string;
}) {
  return (
    <span
      className={cn(
        "inline-flex shrink-0 items-center gap-1 rounded-full px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider",
        toneClasses[tone],
        className,
      )}
    >
      {children}
    </span>
  );
}

export function DemoNotice({
  children,
  icon = "info",
  className,
}: {
  children: ReactNode;
  icon?: string;
  className?: string;
}) {
  return (
    <div
      className={cn(
        "flex items-start gap-3 rounded-2xl border border-primary/15 bg-primary/[0.04] px-4 py-3 text-sm text-on-surface-variant",
        className,
      )}
    >
      <span className="material-symbols-outlined mt-0.5 text-lg text-primary">
        {icon}
      </span>
      <p className="leading-relaxed">{children}</p>
    </div>
  );
}

export function Money({
  amount,
  currency = "EUR",
  className,
}: {
  amount: number;
  currency?: "EUR" | "AIR";
  className?: string;
}) {
  if (currency === "AIR") {
    return (
      <span className={className}>
        {new Intl.NumberFormat("de-DE", {
          minimumFractionDigits: amount % 100 === 0 ? 0 : 2,
          maximumFractionDigits: 2,
        }).format(amount / 100)}{" "}
        AIR
      </span>
    );
  }

  return (
    <span className={className}>
      {new Intl.NumberFormat("de-DE", {
        style: "currency",
        currency: "EUR",
      }).format(amount / 100)}
    </span>
  );
}

export function formatDemoDate(value: string) {
  return new Intl.DateTimeFormat("de-DE").format(new Date(value));
}

export function formatDemoMonth(value: string) {
  return new Intl.DateTimeFormat("de-DE", {
    month: "long",
    year: "numeric",
  }).format(new Date(value));
}

export function initials(name: string) {
  return name
    .split(" ")
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part.charAt(0).toUpperCase())
    .join("");
}

/* ------------------------------------------------------------------ */
/* Transaction metadata                                                */
/* ------------------------------------------------------------------ */

export const transactionSourceMeta: Record<
  DemoTransactionSource,
  { label: string; icon: string }
> = {
  ADMIN: { label: "Bank", icon: "account_balance" },
  TRANSFER: { label: "Überweisung", icon: "swap_horiz" },
  CHECKOUT: { label: "Kartenzahlung", icon: "shopping_bag" },
  DONATION: { label: "Spende", icon: "volunteer_activism" },
  REFUND: { label: "Erstattung", icon: "assignment_return" },
  LOAN_DISBURSEMENT: { label: "Kreditauszahlung", icon: "savings" },
  LOAN_REPAYMENT: { label: "Kreditrate", icon: "payments" },
  CARD_TOPUP: { label: "Kartenaufladung", icon: "credit_card" },
  PAYOUT: { label: "Auszahlung", icon: "paid" },
};

/* ------------------------------------------------------------------ */
/* PIN input                                                           */
/* ------------------------------------------------------------------ */

export function PinDots({
  length = 4,
  filled,
  compact = false,
}: {
  length?: number;
  filled: number;
  compact?: boolean;
}) {
  return (
    <div className={cn("flex justify-center gap-3", compact && "gap-2")}>
      {Array.from({ length }, (_, index) => (
        <div
          key={index}
          aria-hidden="true"
          className={cn(
            "flex items-center justify-center rounded-2xl border font-bold transition-colors",
            compact ? "h-12 w-10 text-xl" : "h-16 w-14 text-3xl",
            index < filled
              ? "border-primary/40 bg-primary-container text-white"
              : "border-white/50 bg-surface-container-low text-on-surface-variant",
          )}
        >
          {index < filled ? "•" : ""}
        </div>
      ))}
    </div>
  );
}

export function PinKeypad({
  onDigit,
  onBackspace,
  disabled = false,
}: {
  onDigit: (digit: string) => void;
  onBackspace: () => void;
  disabled?: boolean;
}) {
  const keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "backspace"];

  return (
    <div className="mx-auto grid w-full max-w-xs grid-cols-3 gap-2.5">
      {keys.map((key, index) =>
        key ? (
          <button
            key={key}
            type="button"
            disabled={disabled}
            onClick={() => (key === "backspace" ? onBackspace() : onDigit(key))}
            className={cn(
              "flex h-14 items-center justify-center rounded-2xl border border-white/50 bg-white/70 text-xl font-semibold text-on-surface backdrop-blur-xl transition-all hover:bg-surface-container active:scale-95 disabled:pointer-events-none disabled:opacity-40",
              key === "backspace" && "text-on-surface-variant",
            )}
          >
            {key === "backspace" ? (
              <span className="material-symbols-outlined text-xl">backspace</span>
            ) : (
              key
            )}
          </button>
        ) : (
          <div key={`empty-${index}`} />
        ),
      )}
    </div>
  );
}

/* ------------------------------------------------------------------ */
/* Decorative QR code                                                  */
/* ------------------------------------------------------------------ */

function hashString(value: string) {
  let hash = 2166136261;

  for (let index = 0; index < value.length; index += 1) {
    hash = Math.imul(hash ^ value.charCodeAt(index), 16777619);
  }

  return hash >>> 0;
}

function createRandom(seed: number) {
  let state = seed;

  return () => {
    state |= 0;
    state = (state + 0x6d2b79f5) | 0;
    let value = Math.imul(state ^ (state >>> 15), 1 | state);
    value = (value + Math.imul(value ^ (value >>> 7), 61 | value)) ^ value;
    return ((value ^ (value >>> 14)) >>> 0) / 4294967296;
  };
}

function finderBit(row: number, col: number, offsetRow: number, offsetCol: number) {
  const localRow = row - offsetRow;
  const localCol = col - offsetCol;

  if (localRow < 0 || localCol < 0 || localRow > 6 || localCol > 6) {
    return null;
  }

  const onOuterRing =
    localRow === 0 ||
    localCol === 0 ||
    localRow === 6 ||
    localCol === 6;
  const inCenter =
    localRow >= 2 && localRow <= 4 && localCol >= 2 && localCol <= 4;

  return onOuterRing || inCenter;
}

export function QrPattern({
  value,
  className,
}: {
  value: string;
  className?: string;
}) {
  const matrix = useMemo(() => {
    const size = 25;
    const random = createRandom(hashString(value) || 1);
    const rows: boolean[][] = [];

    for (let row = 0; row < size; row += 1) {
      const cells: boolean[] = [];

      for (let col = 0; col < size; col += 1) {
        const finderValues = [
          finderBit(row, col, 0, 0),
          finderBit(row, col, 0, size - 7),
          finderBit(row, col, size - 7, 0),
        ];
        const finderValue = finderValues.find((entry) => entry !== null);

        const inSeparator =
          (row <= 7 && col <= 7) ||
          (row <= 7 && col >= size - 8) ||
          (row >= size - 8 && col <= 7);

        if (finderValue !== undefined) {
          cells.push(finderValue);
        } else if (inSeparator) {
          cells.push(false);
        } else {
          cells.push(random() > 0.56);
        }
      }

      rows.push(cells);
    }

    return rows;
  }, [value]);

  return (
    <div
      className={cn(
        "relative aspect-square w-full max-w-[240px] rounded-2xl bg-white p-3 shadow-sm",
        className,
      )}
      aria-hidden="true"
    >
      <div
        className="grid h-full w-full gap-px"
        style={{ gridTemplateColumns: `repeat(${matrix.length}, minmax(0, 1fr))` }}
      >
        {matrix.flatMap((row, rowIndex) =>
          row.map((cell, colIndex) => (
            <div
              key={`${rowIndex}-${colIndex}`}
              className={cn("rounded-[1px]", cell ? "bg-primary" : "bg-white")}
            />
          )),
        )}
      </div>
      <div className="absolute inset-0 flex items-center justify-center">
        <div className="flex h-11 w-11 items-center justify-center rounded-xl border-4 border-white bg-primary text-white shadow-lg">
          <span className="material-symbols-outlined text-xl">account_balance</span>
        </div>
      </div>
    </div>
  );
}
