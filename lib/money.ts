const euroFormatter = new Intl.NumberFormat("de-DE", {
  style: "currency",
  currency: "EUR",
});

const airWholeFormatter = new Intl.NumberFormat("de-DE", {
  minimumFractionDigits: 0,
  maximumFractionDigits: 0,
});

const airFractionFormatter = new Intl.NumberFormat("de-DE", {
  minimumFractionDigits: 2,
  maximumFractionDigits: 2,
});

export function formatEuroFromCents(cents: number) {
  return euroFormatter.format(cents / 100);
}

export function formatAirFromUnits(amount: number) {
  const value = amount / 100;
  const hasFraction = amount % 100 !== 0;

  return `${(hasFraction ? airFractionFormatter : airWholeFormatter).format(value)} AIR`;
}
