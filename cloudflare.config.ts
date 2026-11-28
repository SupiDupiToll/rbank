import { bindings, defineConfig, defineWorker } from "cf/config";

export default defineConfig({
  worker: defineWorker({
    name: "rbank",
    entrypoint: "vinext/server/fetch-handler",
    compatibilityDate: "2026-11-28",
    compatibilityFlags: ["nodejs_compat"],
    // Muss zur Remote-Konfiguration passen, sonst bricht `cf deploy --strict`
    // (CI) mit einem Konfigurationskonflikt ab.
    workersDev: false,
    previewUrls: false,
    assets: {
      htmlHandling: "none",
      notFoundHandling: "none",
      runWorkerFirst: ["/*", "!/_next/static/*", "!/*/_next/static/*"],
    },
    env: {
      ASSETS: bindings.assets(),

      // Öffentliche Runtime-Konfiguration. Diese vier Werte liegen in der
      // Remote-Konfiguration als normale (nicht geheime) Variablen und sind
      // bewusst öffentlich.
      APP_URL: bindings.text("https://rbank.sdtoll.de"),
      NEXT_PUBLIC_STACK_PROJECT_ID: bindings.text("3a1c526e-48e0-4758-badc-35a27c33ac80"),
      NEXT_PUBLIC_STACK_PUBLISHABLE_CLIENT_KEY: bindings.text(
        "pck_3qy9d6d95w8s0ymnk6bk7f5ert4rcp1w18tw28pf92dhg",
      ),
      STACK_ADMIN_EMAILS: bindings.text("admin-rui@sdtoll.de"),

      // Pflicht-Secrets der App. Diese müssen vor dem Deploy gesetzt sein.
      DATABASE_URL: bindings.secret(),
      STACK_SECRET_SERVER_KEY: bindings.secret(),

      // Alle weiteren Werte (Upstash, Card, Embedded Checkout, Apple Wallet /
      // APNs) sind optional und werden im Code über `process.env` gelesen.
      // Sie dürfen als Worker-Secrets gesetzt werden, sind aber nicht
      // deploy-relevant – deshalb hier bewusst nicht als Pflicht-Secrets
      // deklariert.
    },
  }),
});
