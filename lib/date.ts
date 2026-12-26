const germanDateFormatter = new Intl.DateTimeFormat("de-DE");

export function formatGermanDate(dateValue: string | Date) {
  return germanDateFormatter.format(new Date(dateValue));
}

export function toDateInputValue(dateValue: string | Date) {
  return new Date(dateValue).toISOString().slice(0, 10);
}
