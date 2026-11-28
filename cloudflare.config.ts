import { bindings, defineConfig, defineWorker } from "cf/config";

export default defineConfig({
  worker: defineWorker({
    name: "rbank",
    entrypoint: "vinext/server/fetch-handler",
    compatibilityDate: "2026-10-25",
    compatibilityFlags: ["nodejs_compat"],
    assets: {
      htmlHandling: "none",
      notFoundHandling: "none",
      runWorkerFirst: ["/*", "!/_next/static/*", "!/*/_next/static/*"],
    },
    env: {
      ASSETS: bindings.assets(),

      // Runtime-Konfiguration. Die Werte werden lokal aus `.dev.vars`
      // geladen und in der Produktion über `cf workers secrets update`
      // bzw. `vinext-cloudflare deploy --secrets-file` gesetzt.
      APP_URL: bindings.secret(),
      DATABASE_URL: bindings.secret(),
      NEXT_PUBLIC_STACK_PROJECT_ID: bindings.secret(),
      NEXT_PUBLIC_STACK_PUBLISHABLE_CLIENT_KEY: bindings.secret(),
      STACK_SECRET_SERVER_KEY: bindings.secret(),
      STACK_ADMIN_EMAILS: bindings.secret(),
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
