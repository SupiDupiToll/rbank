import { getRequestExecutionContext } from "vinext/shims/request-context";

/**
 * Führt eine Aufgabe nach dem Response weiter aus.
 *
 * Auf Cloudflare Workers wird nicht abgewartete Arbeit am Request-Ende
 * abgebrochen. `waitUntil` hält den Request am Leben, bis die Aufgabe fertig
 * ist. Fehler werden geloggt, damit sie nicht als unbehandelte Rejection den
 * Worker-Isolate beenden.
 */
export function runInBackground(label: string, task: Promise<unknown>) {
  const safeTask = task.catch((error: unknown) => {
    console.error(`Hintergrundaufgabe fehlgeschlagen: ${label}`, error);
  });

  const executionContext = getRequestExecutionContext();
  if (executionContext) {
    executionContext.waitUntil(safeTask);
  }
}
