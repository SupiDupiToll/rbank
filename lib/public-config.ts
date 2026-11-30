/**
 * Öffentliche (client-sichtbare) Konfiguration.
 *
 * Diese Werte dürfen committed werden. Sie werden zur Build-Zeit in die
 * Client-Bundles inlined und im Worker als normale Environment-Variablen
 * gesetzt. So hängt der Build nicht von den Build-Umgebungsvariablen der
 * CI/Dashboard-Konfiguration ab.
 */
export const publicConfig = {
  stackProjectId: "3a1c526e-48e0-4758-badc-35a27c33ac80",
  stackPublishableClientKey:
    "pck_78dt5p3y6ryrmm29zz14n63d5qqcmm0pb4zjf73pnnhc8",
} as const;
