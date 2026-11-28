"use client";

import { useState } from "react";
import { formatAirFromUnits, formatEuroFromCents } from "@/lib/money";
import { cn } from "@/lib/utils";
import {
  demoAdminActiveLoans,
  demoAdminCustomers,
  demoAdminFestgeldAccounts,
  demoAdminPendingLoans,
  demoAirTransactions,
  demoLoanProducts,
  demoMerchants,
  demoTransactions,
  type DemoAdminCustomer,
} from "@/components/demos/demo-data";
import {
  DemoButton,
  DemoNotice,
  Panel,
  SectionLabel,
  StatusPill,
  formatDemoDate,
  initials,
  transactionSourceMeta,
  useDemoFeedback,
} from "@/components/demos/demo-ui";

const adminTabs = [
  { id: "overview", label: "Übersicht", icon: "dashboard" },
  { id: "customers", label: "Kunden", icon: "group" },
  { id: "festgeld", label: "Festgeld", icon: "savings" },
  { id: "loans", label: "Kredite", icon: "request_quote" },
  { id: "merchants", label: "Händler", icon: "storefront" },
  { id: "aircoin", label: "AirCoin", icon: "currency_bitcoin" },
] as const;

type AdminTab = (typeof adminTabs)[number]["id"];

export function DemoAdmin() {
  const { block } = useDemoFeedback();
  const [tab, setTab] = useState<AdminTab>("overview");
  const [selectedCustomerId, setSelectedCustomerId] = useState(
    demoAdminCustomers[0].customerId,
  );

  const selectedCustomer =
    demoAdminCustomers.find(
      (customer) => customer.customerId === selectedCustomerId,
    ) ?? demoAdminCustomers[0];

  const totalBalance = demoAdminCustomers.reduce(
    (sum, customer) => sum + customer.balanceCents,
    0,
  );
  const totalAir = demoAdminCustomers.reduce(
    (sum, customer) => sum + customer.airBalance,
    0,
  );
  const activeFestgeldVolume = demoAdminFestgeldAccounts
    .filter((account) => account.status === "ACTIVE")
    .reduce((sum, account) => sum + account.amount, 0);
  const activeLoanVolume = demoAdminActiveLoans.reduce(
    (sum, loan) => sum + loan.remainingAmount,
    0,
  );
  const merchantVolume = demoMerchants.reduce(
    (sum, merchant) => sum + merchant.totalVolumeCents,
    0,
  );

  return (
    <div className="space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <SectionLabel>Verwaltung</SectionLabel>
          <h1 className="font-display mt-2 text-4xl font-bold tracking-tight text-on-surface">
            Admin-Demo
          </h1>
          <p className="mt-2 max-w-2xl text-sm leading-relaxed text-on-surface-variant">
            Ein Blick in die Bankverwaltung: Kunden, Buchungen, Festgeld,
            Kredite, Händler und AirCoin. Alle Aktionen sind deaktiviert.
          </p>
        </div>
        <StatusPill tone="amber" className="px-3 py-1.5">
          <span className="material-symbols-outlined text-sm">lock</span>
          Schreibgeschützt
        </StatusPill>
      </header>

      <div className="hide-scrollbar flex gap-1 overflow-x-auto rounded-2xl border border-white/40 bg-white/60 p-1 backdrop-blur-xl">
        {adminTabs.map((entry) => (
          <button
            key={entry.id}
            type="button"
            onClick={() => setTab(entry.id)}
            className={cn(
              "flex shrink-0 items-center gap-2 rounded-xl px-4 py-2 text-sm font-semibold transition-colors",
              tab === entry.id
                ? "bg-primary-container text-white"
                : "text-on-surface-variant hover:bg-surface-container hover:text-on-surface",
            )}
          >
            <span className="material-symbols-outlined text-[18px]">
              {entry.icon}
            </span>
            {entry.label}
          </button>
        ))}
      </div>

      {tab === "overview" ? (
        <div className="space-y-6">
          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
            <KpiCard
              label="Kunden"
              value={String(demoAdminCustomers.length)}
              hint={`${demoAdminCustomers.filter((customer) => customer.blocked).length} gesperrt`}
              icon="group"
            />
            <KpiCard
              label="Einlagen"
              value={formatEuroFromCents(totalBalance)}
              hint="über alle Girokonten"
              icon="account_balance"
            />
            <KpiCard
              label="Festgeld"
              value={formatEuroFromCents(activeFestgeldVolume)}
              hint="aktiv angelegt"
              icon="savings"
            />
            <KpiCard
              label="Kreditvolumen"
              value={formatEuroFromCents(activeLoanVolume)}
              hint={`${demoAdminActiveLoans.length} aktive Kredite`}
              icon="request_quote"
            />
            <KpiCard
              label="Offene Anträge"
              value={String(demoAdminPendingLoans.length)}
              hint="warten auf Prüfung"
              icon="pending_actions"
              tone="amber"
            />
            <KpiCard
              label="AirCoin"
              value={formatAirFromUnits(totalAir)}
              hint="im Umlauf"
              icon="currency_bitcoin"
              tone="violet"
            />
          </div>

          <div className="grid gap-4 lg:grid-cols-2">
            <Panel>
              <div className="flex items-center justify-between">
                <div>
                  <SectionLabel>Kreditanfragen</SectionLabel>
                  <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                    Wartet auf Prüfung
                  </h2>
                </div>
                <StatusPill tone="amber">
                  {demoAdminPendingLoans.length} offen
                </StatusPill>
              </div>

              <div className="mt-4 space-y-2">
                {demoAdminPendingLoans.map((loan) => (
                  <div
                    key={loan.id}
                    className="flex flex-wrap items-center justify-between gap-3 rounded-2xl bg-surface-container/60 px-4 py-3"
                  >
                    <div className="min-w-0">
                      <p className="truncate text-sm font-semibold text-on-surface">
                        {loan.customerName}
                      </p>
                      <p className="text-xs text-on-surface-variant">
                        {loan.productName} · {formatEuroFromCents(loan.amount)} ·{" "}
                        {loan.termMonths} Monate
                      </p>
                    </div>
                    <div className="flex gap-2">
                      <DemoButton
                        size="sm"
                        onClick={() =>
                          block({
                            title: "Antrag nicht genehmigt",
                            description:
                              "In der Demo werden keine Kredite genehmigt oder ausgezahlt.",
                            icon: "check_circle",
                          })
                        }
                      >
                        Genehmigen
                      </DemoButton>
                      <DemoButton
                        size="sm"
                        variant="danger"
                        onClick={() =>
                          block({
                            title: "Antrag nicht abgelehnt",
                            description:
                              "In der Demo werden keine Kreditanträge bearbeitet.",
                            icon: "cancel",
                          })
                        }
                      >
                        Ablehnen
                      </DemoButton>
                    </div>
                  </div>
                ))}
              </div>
            </Panel>

            <Panel>
              <div className="flex items-center justify-between">
                <div>
                  <SectionLabel>Buchungen</SectionLabel>
                  <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                    Letzte Aktivitäten
                  </h2>
                </div>
                <StatusPill tone="sky">
                  {formatEuroFromCents(merchantVolume)} Händler
                </StatusPill>
              </div>

              <div className="mt-4 space-y-1">
                {demoTransactions.slice(0, 5).map((transaction) => {
                  const meta = transactionSourceMeta[transaction.source];

                  return (
                    <div
                      key={transaction.id}
                      className="flex items-center justify-between gap-3 rounded-xl px-2 py-2"
                    >
                      <div className="flex min-w-0 items-center gap-2.5">
                        <span className="material-symbols-outlined text-lg text-primary">
                          {meta.icon}
                        </span>
                        <div className="min-w-0">
                          <p className="truncate text-sm font-medium text-on-surface">
                            {transaction.description}
                          </p>
                          <p className="text-xs text-on-surface-variant">
                            {formatDemoDate(transaction.date)} · {meta.label}
                          </p>
                        </div>
                      </div>
                      <p
                        className={cn(
                          "shrink-0 text-sm font-semibold",
                          transaction.type === "INCOMING"
                            ? "text-emerald-600"
                            : "text-on-surface",
                        )}
                      >
                        {transaction.type === "INCOMING" ? "+" : "−"}
                        {transaction.currency === "AIR"
                          ? formatAirFromUnits(transaction.amount)
                          : formatEuroFromCents(transaction.amount)}
                      </p>
                    </div>
                  );
                })}
              </div>
            </Panel>
          </div>

          <DemoNotice icon="info">
            Diese Admin-Ansicht zeigt Beispieldaten. Genehmigungen, Buchungen,
            Sperren und Auszahlungen sind in der Demo deaktiviert.
          </DemoNotice>
        </div>
      ) : null}

      {tab === "customers" ? (
        <div className="grid gap-5 lg:grid-cols-5">
          <Panel className="overflow-hidden p-0 lg:col-span-3">
            <div className="flex items-center justify-between border-b border-white/40 px-5 py-4">
              <div>
                <SectionLabel>Kundenverwaltung</SectionLabel>
                <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                  {demoAdminCustomers.length} Kunden
                </h2>
              </div>
              <DemoButton
                size="sm"
                variant="outline"
                icon="person_add"
                onClick={() =>
                  block({
                    title: "Kunde nicht angelegt",
                    description:
                      "In der Demo können keine neuen Kunden erstellt werden.",
                    icon: "person_add",
                  })
                }
              >
                Neuer Kunde
              </DemoButton>
            </div>

            <div className="divide-y divide-white/30">
              {demoAdminCustomers.map((customer) => (
                <CustomerRow
                  key={customer.customerId}
                  customer={customer}
                  selected={customer.customerId === selectedCustomer.customerId}
                  onSelect={() => setSelectedCustomerId(customer.customerId)}
                />
              ))}
            </div>
          </Panel>

          <div className="space-y-4 lg:col-span-2">
            <Panel>
              <div className="flex items-start justify-between gap-3">
                <div className="flex items-center gap-3">
                  <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-primary-container text-sm font-bold text-white">
                    {initials(selectedCustomer.displayName)}
                  </div>
                  <div className="min-w-0">
                    <p className="truncate font-semibold text-on-surface">
                      {selectedCustomer.displayName}
                    </p>
                    <p className="font-mono text-xs text-on-surface-variant">
                      #{selectedCustomer.customerId}
                    </p>
                  </div>
                </div>
                <StatusPill tone={selectedCustomer.blocked ? "rose" : "emerald"}>
                  {selectedCustomer.blocked ? "Gesperrt" : "Aktiv"}
                </StatusPill>
              </div>

              <div className="mt-4 space-y-2 text-sm">
                <InfoRow label="E-Mail" value={selectedCustomer.email} />
                <InfoRow
                  label="Girokonto"
                  value={formatEuroFromCents(selectedCustomer.balanceCents)}
                />
                <InfoRow
                  label="AirCoin"
                  value={formatAirFromUnits(selectedCustomer.airBalance)}
                />
                <InfoRow
                  label="Kunde seit"
                  value={formatDemoDate(selectedCustomer.joinedAt)}
                />
                <InfoRow label="Stack-ID" value={selectedCustomer.stackUserId} mono />
              </div>

              <div className="mt-4 grid grid-cols-3 gap-2">
                <DemoButton
                  size="sm"
                  variant="outline"
                  icon="add"
                  onClick={() =>
                    block({
                      title: "Einzahlung nicht gebucht",
                      description:
                        "In der Demo werden keine manuellen Buchungen erstellt.",
                      icon: "add",
                    })
                  }
                >
                  Einzahlen
                </DemoButton>
                <DemoButton
                  size="sm"
                  variant="outline"
                  icon="remove"
                  onClick={() =>
                    block({
                      title: "Auszahlung nicht gebucht",
                      description:
                        "In der Demo werden keine manuellen Buchungen erstellt.",
                      icon: "remove",
                    })
                  }
                >
                  Auszahlen
                </DemoButton>
                <DemoButton
                  size="sm"
                  variant={selectedCustomer.blocked ? "outline" : "danger"}
                  icon={selectedCustomer.blocked ? "lock_open" : "block"}
                  onClick={() =>
                    block({
                      title: selectedCustomer.blocked
                        ? "Kunde bleibt gesperrt"
                        : "Kunde nicht gesperrt",
                      description:
                        "Sperren und Entsperren sind in der Demo deaktiviert.",
                      icon: selectedCustomer.blocked ? "lock_open" : "block",
                    })
                  }
                >
                  {selectedCustomer.blocked ? "Entsperren" : "Sperren"}
                </DemoButton>
              </div>
            </Panel>

            <Panel className="overflow-hidden p-0">
              <div className="border-b border-white/40 px-4 py-3">
                <SectionLabel>Buchungen</SectionLabel>
              </div>
              <div className="divide-y divide-white/30">
                {selectedCustomer.transactions.map((transaction) => (
                  <div
                    key={transaction.id}
                    className="flex items-center justify-between gap-3 px-4 py-3"
                  >
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium text-on-surface">
                        {transaction.description}
                      </p>
                      <p className="text-xs text-on-surface-variant">
                        {formatDemoDate(transaction.date)} ·{" "}
                        {transactionSourceMeta[transaction.source].label}
                      </p>
                    </div>
                    <p
                      className={cn(
                        "shrink-0 text-sm font-semibold",
                        transaction.type === "INCOMING"
                          ? "text-emerald-600"
                          : "text-on-surface",
                      )}
                    >
                      {transaction.type === "INCOMING" ? "+" : "−"}
                      {transaction.currency === "AIR"
                        ? formatAirFromUnits(transaction.amount)
                        : formatEuroFromCents(transaction.amount)}
                    </p>
                  </div>
                ))}
              </div>
            </Panel>
          </div>
        </div>
      ) : null}

      {tab === "festgeld" ? (
        <div className="space-y-4">
          <div className="grid gap-4 sm:grid-cols-3">
            <KpiCard
              label="Festgeld gesamt"
              value={formatEuroFromCents(
                demoAdminFestgeldAccounts.reduce(
                  (sum, account) => sum + account.amount,
                  0,
                ),
              )}
              hint={`${demoAdminFestgeldAccounts.length} Konten`}
              icon="savings"
            />
            <KpiCard
              label="Aktiv"
              value={formatEuroFromCents(activeFestgeldVolume)}
              hint="gebundenes Guthaben"
              icon="lock"
            />
            <KpiCard
              label="Verfügbar"
              value={formatEuroFromCents(
                demoAdminFestgeldAccounts
                  .filter((account) => account.status === "UNLOCKED")
                  .reduce((sum, account) => sum + account.amount, 0),
              )}
              hint="bereit zur Auszahlung"
              icon="lock_open"
              tone="emerald"
            />
          </div>

          <Panel className="overflow-hidden p-0">
            <div className="flex items-center justify-between border-b border-white/40 px-5 py-4">
              <div>
                <SectionLabel>Festgeldkonten</SectionLabel>
                <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                  Alle Konten
                </h2>
              </div>
              <DemoButton
                size="sm"
                variant="outline"
                icon="add"
                onClick={() =>
                  block({
                    title: "Kein Festgeld angelegt",
                    description:
                      "In der Demo werden keine Festgeldkonten für Kunden eröffnet.",
                    icon: "savings",
                  })
                }
              >
                Festgeld anlegen
              </DemoButton>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full min-w-[760px] text-sm">
                <thead>
                  <tr className="border-b border-white/40 text-left text-[11px] uppercase tracking-wider text-on-surface-variant">
                    <th className="px-5 py-3 font-semibold">Kunde</th>
                    <th className="px-5 py-3 font-semibold">Bezeichnung</th>
                    <th className="px-5 py-3 font-semibold">Betrag</th>
                    <th className="px-5 py-3 font-semibold">Zins</th>
                    <th className="px-5 py-3 font-semibold">Laufzeit</th>
                    <th className="px-5 py-3 font-semibold">Status</th>
                    <th className="px-5 py-3 font-semibold">Aktion</th>
                  </tr>
                </thead>
                <tbody>
                  {demoAdminFestgeldAccounts.map((account) => (
                    <tr
                      key={account.id}
                      className="border-b border-white/30 last:border-0"
                    >
                      <td className="px-5 py-4">
                        <p className="font-semibold text-on-surface">
                          {account.customerName}
                        </p>
                        <p className="font-mono text-[11px] text-on-surface-variant">
                          #{account.customerId}
                        </p>
                      </td>
                      <td className="px-5 py-4 text-on-surface">
                        {account.label}
                      </td>
                      <td className="px-5 py-4 font-semibold text-on-surface">
                        {formatEuroFromCents(account.amount)}
                      </td>
                      <td className="px-5 py-4 text-on-surface-variant">
                        {account.interestRate.toFixed(2)}%
                      </td>
                      <td className="px-5 py-4 text-on-surface-variant">
                        {formatDemoDate(account.startDate)} –{" "}
                        {formatDemoDate(account.endDate)}
                      </td>
                      <td className="px-5 py-4">
                        <StatusPill
                          tone={
                            account.status === "UNLOCKED" ? "emerald" : "violet"
                          }
                        >
                          {account.status === "UNLOCKED"
                            ? "Verfügbar"
                            : account.status === "PAID_OUT"
                              ? "Ausgezahlt"
                              : "Aktiv"}
                        </StatusPill>
                      </td>
                      <td className="px-5 py-4">
                        {account.status === "UNLOCKED" ? (
                          <button
                            type="button"
                            onClick={() =>
                              block({
                                title: "Auszahlung nicht ausgeführt",
                                description:
                                  "In der Demo wird kein Festgeld ausgezahlt.",
                                icon: "paid",
                              })
                            }
                            className="rounded-full bg-primary-container px-3 py-1.5 text-xs font-semibold text-white"
                          >
                            Auszahlen
                          </button>
                        ) : (
                          <span className="text-xs text-on-surface-variant/60">
                            —
                          </span>
                        )}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Panel>
        </div>
      ) : null}

      {tab === "loans" ? (
        <div className="space-y-5">
          <Panel className="overflow-hidden p-0">
            <div className="flex items-center justify-between border-b border-white/40 px-5 py-4">
              <div>
                <SectionLabel>Kreditprodukte</SectionLabel>
                <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                  Konditionen
                </h2>
              </div>
              <DemoButton
                size="sm"
                variant="outline"
                icon="add"
                onClick={() =>
                  block({
                    title: "Produkt nicht angelegt",
                    description:
                      "In der Demo können keine Kreditprodukte erstellt werden.",
                    icon: "add",
                  })
                }
              >
                Neues Produkt
              </DemoButton>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[700px] text-sm">
                <thead>
                  <tr className="border-b border-white/40 text-left text-[11px] uppercase tracking-wider text-on-surface-variant">
                    <th className="px-5 py-3 font-semibold">Produkt</th>
                    <th className="px-5 py-3 font-semibold">Betrag</th>
                    <th className="px-5 py-3 font-semibold">Laufzeit</th>
                    <th className="px-5 py-3 font-semibold">Zins</th>
                    <th className="px-5 py-3 font-semibold">Gebühr</th>
                    <th className="px-5 py-3 font-semibold">Status</th>
                  </tr>
                </thead>
                <tbody>
                  {demoLoanProducts.map((product) => (
                    <tr
                      key={product.id}
                      className="border-b border-white/30 last:border-0"
                    >
                      <td className="px-5 py-4">
                        <p className="font-semibold text-on-surface">
                          {product.name}
                        </p>
                        <p className="text-xs text-on-surface-variant">
                          {product.description}
                        </p>
                      </td>
                      <td className="px-5 py-4 text-on-surface-variant">
                        {formatEuroFromCents(product.minAmount)} –{" "}
                        {formatEuroFromCents(product.maxAmount)}
                      </td>
                      <td className="px-5 py-4 text-on-surface-variant">
                        {product.minTermMonths}–{product.maxTermMonths} Monate
                      </td>
                      <td className="px-5 py-4 font-semibold text-on-surface">
                        {product.interestRate.toFixed(2)}%
                      </td>
                      <td className="px-5 py-4 text-on-surface-variant">
                        {product.oneTimeFeeCents
                          ? formatEuroFromCents(product.oneTimeFeeCents)
                          : "—"}
                      </td>
                      <td className="px-5 py-4">
                        <StatusPill tone="emerald">Aktiv</StatusPill>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Panel>

          <Panel>
            <div className="flex items-center justify-between">
              <div>
                <SectionLabel>Kreditanfragen</SectionLabel>
                <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                  {demoAdminPendingLoans.length} offen
                </h2>
              </div>
              <StatusPill tone="amber">Prüfung</StatusPill>
            </div>

            <div className="mt-4 space-y-2">
              {demoAdminPendingLoans.map((loan) => (
                <div
                  key={loan.id}
                  className="flex flex-wrap items-center justify-between gap-3 rounded-2xl bg-surface-container/60 px-4 py-3"
                >
                  <div className="min-w-0">
                    <p className="truncate text-sm font-semibold text-on-surface">
                      {loan.customerName}{" "}
                      <span className="font-mono text-xs text-on-surface-variant">
                        #{loan.customerId}
                      </span>
                    </p>
                    <p className="text-xs text-on-surface-variant">
                      {loan.productName} · {formatEuroFromCents(loan.amount)} ·{" "}
                      {loan.termMonths} Monate ·{" "}
                      {formatEuroFromCents(loan.monthlyPayment)}/Monat
                    </p>
                  </div>
                  <div className="flex gap-2">
                    <DemoButton
                      size="sm"
                      onClick={() =>
                        block({
                          title: "Antrag nicht genehmigt",
                          description:
                            "In der Demo werden keine Kredite genehmigt oder ausgezahlt.",
                          icon: "check_circle",
                        })
                      }
                    >
                      Genehmigen
                    </DemoButton>
                    <DemoButton
                      size="sm"
                      variant="danger"
                      onClick={() =>
                        block({
                          title: "Antrag nicht abgelehnt",
                          description:
                            "In der Demo werden keine Kreditanträge bearbeitet.",
                          icon: "cancel",
                        })
                      }
                    >
                      Ablehnen
                    </DemoButton>
                  </div>
                </div>
              ))}
            </div>
          </Panel>

          <Panel className="overflow-hidden p-0">
            <div className="border-b border-white/40 px-5 py-4">
              <SectionLabel>Aktive Kredite</SectionLabel>
              <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                {demoAdminActiveLoans.length} laufend
              </h2>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[700px] text-sm">
                <thead>
                  <tr className="border-b border-white/40 text-left text-[11px] uppercase tracking-wider text-on-surface-variant">
                    <th className="px-5 py-3 font-semibold">Kunde</th>
                    <th className="px-5 py-3 font-semibold">Produkt</th>
                    <th className="px-5 py-3 font-semibold">Betrag</th>
                    <th className="px-5 py-3 font-semibold">Rest</th>
                    <th className="px-5 py-3 font-semibold">Rate</th>
                    <th className="px-5 py-3 font-semibold">Fortschritt</th>
                  </tr>
                </thead>
                <tbody>
                  {demoAdminActiveLoans.map((loan) => {
                    const progress = Math.round(
                      ((loan.amount - loan.remainingAmount) / loan.amount) * 100,
                    );

                    return (
                      <tr
                        key={loan.id}
                        className="border-b border-white/30 last:border-0"
                      >
                        <td className="px-5 py-4">
                          <p className="font-semibold text-on-surface">
                            {loan.customerName}
                          </p>
                          <p className="font-mono text-[11px] text-on-surface-variant">
                            #{loan.customerId}
                          </p>
                        </td>
                        <td className="px-5 py-4 text-on-surface">
                          {loan.productName}
                        </td>
                        <td className="px-5 py-4 text-on-surface-variant">
                          {formatEuroFromCents(loan.amount)}
                        </td>
                        <td className="px-5 py-4 font-semibold text-on-surface">
                          {formatEuroFromCents(loan.remainingAmount)}
                        </td>
                        <td className="px-5 py-4 text-on-surface-variant">
                          {formatEuroFromCents(loan.monthlyPayment)}
                        </td>
                        <td className="px-5 py-4">
                          <div className="flex items-center gap-2">
                            <div className="h-2 w-20 overflow-hidden rounded-full bg-surface-container-highest">
                              <div
                                className="h-full rounded-full bg-primary-container"
                                style={{ width: `${progress}%` }}
                              />
                            </div>
                            <span className="text-xs text-on-surface-variant">
                              {progress}%
                            </span>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </Panel>
        </div>
      ) : null}

      {tab === "merchants" ? (
        <div className="space-y-5">
          <div className="grid gap-4 sm:grid-cols-3">
            <KpiCard
              label="Händler"
              value={String(demoMerchants.length)}
              hint="aktive Shops"
              icon="storefront"
            />
            <KpiCard
              label="Volumen gesamt"
              value={formatEuroFromCents(merchantVolume)}
              hint="alle Zahlungen"
              icon="payments"
            />
            <KpiCard
              label="Offene Sessions"
              value={String(
                demoMerchants.reduce(
                  (sum, merchant) =>
                    sum +
                    merchant.sessions.filter(
                      (session) => session.status === "PENDING",
                    ).length,
                  0,
                ),
              )}
              hint="warten auf Zahlung"
              icon="pending_actions"
              tone="amber"
            />
          </div>

          {demoMerchants.map((merchant) => (
            <Panel key={merchant.id} className="overflow-hidden p-0">
              <div className="flex flex-wrap items-center justify-between gap-3 border-b border-white/40 px-5 py-4">
                <div className="flex items-center gap-3">
                  <span className="flex h-11 w-11 items-center justify-center rounded-xl bg-primary-container text-sm font-bold text-white">
                    {initials(merchant.name)}
                  </span>
                  <div>
                    <h2 className="font-headline-md text-headline-md text-on-surface">
                      {merchant.name}
                    </h2>
                    <p className="font-mono text-[11px] text-on-surface-variant">
                      {merchant.merchantId}
                    </p>
                  </div>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                  <StatusPill tone="sky">
                    Heute {formatEuroFromCents(merchant.volumeTodayCents)}
                  </StatusPill>
                  <StatusPill tone="violet">
                    Monat {formatEuroFromCents(merchant.volumeMonthCents)}
                  </StatusPill>
                  <DemoButton
                    size="sm"
                    variant="outline"
                    icon="key"
                    onClick={() =>
                      block({
                        title: "Zugangsdaten ausgeblendet",
                        description:
                          "Merchant-Secrets und Webhook-Keys werden in der Demo nicht angezeigt.",
                        icon: "key",
                      })
                    }
                  >
                    API
                  </DemoButton>
                </div>
              </div>

              <div className="overflow-x-auto">
                <table className="w-full min-w-[680px] text-sm">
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
                    {merchant.sessions.map((session) => (
                      <tr
                        key={session.token}
                        className="border-b border-white/30 last:border-0"
                      >
                        <td className="px-5 py-4">
                          <StatusPill
                            tone={
                              session.status === "COMPLETED"
                                ? "emerald"
                                : session.status === "PENDING"
                                  ? "amber"
                                  : session.status === "REFUNDED"
                                    ? "sky"
                                    : "slate"
                            }
                          >
                            {session.status === "COMPLETED"
                              ? "Bezahlt"
                              : session.status === "PENDING"
                                ? "Offen"
                                : session.status === "REFUNDED"
                                  ? "Erstattet"
                                  : "Storniert"}
                          </StatusPill>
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
                                    "In der Demo wird kein Geld zurückerstattet.",
                                  icon: "assignment_return",
                                })
                              }
                              className="rounded-full bg-surface-container px-3 py-1.5 text-xs font-semibold text-on-surface transition-colors hover:bg-surface-container-high"
                            >
                              Refund
                            </button>
                          ) : (
                            <span className="text-xs text-on-surface-variant/60">
                              —
                            </span>
                          )}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </Panel>
          ))}
        </div>
      ) : null}

      {tab === "aircoin" ? (
        <div className="space-y-5">
          <div className="grid gap-4 sm:grid-cols-3">
            <KpiCard
              label="Im Umlauf"
              value={formatAirFromUnits(totalAir)}
              hint="über alle Kunden"
              icon="currency_bitcoin"
              tone="violet"
            />
            <KpiCard
              label="Transaktionen"
              value={String(demoAirTransactions.length)}
              hint="in dieser Demo"
              icon="receipt_long"
            />
            <KpiCard
              label="Kunden mit AIR"
              value={String(
                demoAdminCustomers.filter((customer) => customer.airBalance > 0)
                  .length,
              )}
              hint="aktive AirCoin-Konten"
              icon="group"
              tone="emerald"
            />
          </div>

          <Panel className="overflow-hidden p-0">
            <div className="flex items-center justify-between border-b border-white/40 px-5 py-4">
              <div>
                <SectionLabel>AirCoin</SectionLabel>
                <h2 className="font-headline-md text-headline-md mt-1 text-on-surface">
                  Letzte AIR-Buchungen
                </h2>
              </div>
              <DemoButton
                size="sm"
                icon="add"
                onClick={() =>
                  block({
                    title: "AIR nicht gebucht",
                    description:
                      "In der Demo werden keine AirCoins erstellt oder verteilt.",
                    icon: "currency_bitcoin",
                  })
                }
              >
                AIR buchen
              </DemoButton>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full min-w-[640px] text-sm">
                <thead>
                  <tr className="border-b border-white/40 text-left text-[11px] uppercase tracking-wider text-on-surface-variant">
                    <th className="px-5 py-3 font-semibold">Datum</th>
                    <th className="px-5 py-3 font-semibold">Kunde</th>
                    <th className="px-5 py-3 font-semibold">Beschreibung</th>
                    <th className="px-5 py-3 font-semibold">Betrag</th>
                  </tr>
                </thead>
                <tbody>
                  {demoAirTransactions.map((transaction) => (
                    <tr
                      key={transaction.id}
                      className="border-b border-white/30 last:border-0"
                    >
                      <td className="px-5 py-4 text-on-surface-variant">
                        {formatDemoDate(transaction.date)}
                      </td>
                      <td className="px-5 py-4">
                        <p className="font-semibold text-on-surface">
                          {transaction.customerName}
                        </p>
                        <p className="font-mono text-[11px] text-on-surface-variant">
                          #{transaction.customerId}
                        </p>
                      </td>
                      <td className="px-5 py-4 text-on-surface">
                        {transaction.description}
                      </td>
                      <td
                        className={cn(
                          "px-5 py-4 font-semibold",
                          transaction.type === "INCOMING"
                            ? "text-emerald-600"
                            : "text-on-surface",
                        )}
                      >
                        {transaction.type === "INCOMING" ? "+" : "−"}
                        {formatAirFromUnits(transaction.amount)}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </Panel>

          <DemoNotice icon="info">
            AirCoin ist eine interne Prämienwährung. In der Demo werden keine AIR
            gebucht oder ausgezahlt.
          </DemoNotice>
        </div>
      ) : null}
    </div>
  );
}

function KpiCard({
  label,
  value,
  hint,
  icon,
  tone = "primary",
}: {
  label: string;
  value: string;
  hint: string;
  icon: string;
  tone?: "primary" | "amber" | "violet" | "emerald";
}) {
  const toneClasses = {
    primary: "text-primary",
    amber: "text-amber-600",
    violet: "text-violet-600",
    emerald: "text-emerald-600",
  };

  return (
    <div className="glass-card mesh-gradient rounded-2xl p-5">
      <div className="flex items-center justify-between">
        <p className="font-label-sm text-label-sm text-on-surface-variant/80">
          {label}
        </p>
        <span
          className={cn(
            "material-symbols-outlined text-xl",
            toneClasses[tone],
          )}
        >
          {icon}
        </span>
      </div>
      <p className="font-display mt-2 text-2xl font-bold tracking-tight text-on-surface">
        {value}
      </p>
      <p className="mt-1 text-xs text-on-surface-variant/70">{hint}</p>
    </div>
  );
}

function CustomerRow({
  customer,
  selected,
  onSelect,
}: {
  customer: DemoAdminCustomer;
  selected: boolean;
  onSelect: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onSelect}
      className={cn(
        "flex w-full items-center gap-3 px-5 py-4 text-left transition-colors",
        selected ? "bg-primary/[0.05]" : "hover:bg-surface-container/60",
      )}
    >
      <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-primary-container text-xs font-bold text-white">
        {initials(customer.displayName)}
      </span>
      <span className="min-w-0 flex-1">
        <span className="flex items-center gap-2">
          <span className="truncate text-sm font-semibold text-on-surface">
            {customer.displayName}
          </span>
          {customer.blocked ? (
            <StatusPill tone="rose">Gesperrt</StatusPill>
          ) : null}
        </span>
        <span className="font-label-sm text-label-sm block truncate text-on-surface-variant">
          #{customer.customerId} · {customer.email}
        </span>
      </span>
      <span className="shrink-0 text-right">
        <span className="block text-sm font-semibold text-on-surface">
          {formatEuroFromCents(customer.balanceCents)}
        </span>
        <span className="block text-xs text-on-surface-variant">
          {formatAirFromUnits(customer.airBalance)}
        </span>
      </span>
      <span className="material-symbols-outlined text-base text-on-surface-variant/50">
        chevron_right
      </span>
    </button>
  );
}

function InfoRow({
  label,
  value,
  mono = false,
}: {
  label: string;
  value: string;
  mono?: boolean;
}) {
  return (
    <div className="flex items-start justify-between gap-3">
      <span className="text-on-surface-variant">{label}</span>
      <span
        className={cn(
          "text-right text-on-surface",
          mono ? "font-mono text-xs" : "font-medium",
        )}
      >
        {value}
      </span>
    </div>
  );
}
