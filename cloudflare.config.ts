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

      // Geheime Runtime-Konfiguration. Die Werte werden lokal aus `.dev.vars`
      // geladen und in der Produktion über `cf workers secrets update`
      // bzw. `vinext-cloudflare deploy --secrets-file` gesetzt.
      DATABASE_URL: bindings.secret(),
      STACK_SECRET_SERVER_KEY: bindings.secret(),
      UPSTASH_REDIS_REST_URL: bindings.secret(),
      UPSTASH_REDIS_REST_TOKEN: bindings.secret(),
      RBANK_EMBED_CHECKOUT_KEY: bindings.secret(),
      RBANK_EMBED_FRAME_ANCESTORS: bindings.secret(),
      CARD_WEBHOOK_SECRET: bindings.secret(),
      CARD_IFRAME_URL: bindings.secret(),
      CARD_NOTIFY_EMAIL: bindings.secret(),

      // Apple Wallet / APNs
      APPLE_WALLET_LINK_SECRET: bindings.secret(),
      APPLE_WALLET_CARD_SECRET: bindings.secret(),
      APPLE_WALLET_PASS_TYPE_IDENTIFIER: bindings.secret(),
      APPLE_WALLET_TEAM_IDENTIFIER: bindings.secret(),
      APPLE_WALLET_ORGANIZATION_NAME: bindings.secret(),
      APPLE_WALLET_PASS_DESCRIPTION: bindings.secret(),
      APPLE_WALLET_PASS_CERT_PATH: bindings.secret(),
      APPLE_WALLET_PASS_KEY_PATH: bindings.secret(),
      APPLE_WALLET_WWDR_CERT_PATH: bindings.secret(),
      APPLE_WALLET_LOGO_TEXT: bindings.secret(),
      APPLE_WALLET_BUNDLE_ID: bindings.secret(),
      APPLE_WALLET_FEATURED_ACTIONS: bindings.secret(),
      APPLE_WALLET_PASS_CERT_PASSWORD: bindings.secret(),
      APPLE_WALLET_PASS_CERT_PEM: bindings.secret(),
      APPLE_WALLET_PASS_KEY_PEM: bindings.secret(),
      APPLE_WALLET_WWDR_CERT_PEM: bindings.secret(),
      APPLE_APNS_TEAM_ID: bindings.secret(),
      APPLE_APNS_KEY_ID: bindings.secret(),
      APPLE_APNS_PRIVATE_KEY: bindings.secret(),
      APPLE_APNS_BUNDLE_ID: bindings.secret(),
      APPLE_APNS_ENVIRONMENT: bindings.secret(),
    },
  }),
});
