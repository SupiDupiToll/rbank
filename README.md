<p align="center">
  <img src="docs/rbank.png" alt="RBank – Banking, Payments und Payouts" width="100%">
</p>

<h1 align="center">RBank</h1>

<p align="center">
  <strong>Banking, das dir gehört. Zahlungen, die ankommen.</strong><br>
  Self-hosted Online-Banking mit Kunden-Dashboard, Admin-Panel, Händler-Zahlungsgateway und Festgeld.
</p>

<p align="center">
  <a href="https://rbank.sdtoll.de"><img alt="Live" src="https://img.shields.io/badge/Live-rbank.sdtoll.de-022448?style=flat-square"></a>
  <a href="https://github.com/SupiDupiToll/rbank"><img alt="GitHub" src="https://img.shields.io/badge/GitHub-SupiDupiToll%2Frbank-181717?style=flat-square&logo=github"></a>
  <img alt="React 19" src="https://img.shields.io/badge/React-19-61DAFB?style=flat-square&logo=react&logoColor=0b0d0e">
  <img alt="Vite" src="https://img.shields.io/badge/Vite-8-646CFF?style=flat-square&logo=vite&logoColor=white">
  <img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-5.9-3178C6?style=flat-square&logo=typescript&logoColor=white">
  <img alt="Prisma 6" src="https://img.shields.io/badge/Prisma-6-2D3748?style=flat-square&logo=prisma&logoColor=white">
  <img alt="Cloudflare Workers" src="https://img.shields.io/badge/Cloudflare-Workers-F38020?style=flat-square&logo=cloudflare&logoColor=white">
  <img alt="License" src="https://img.shields.io/badge/License-CC%20BY--NC%204.0-lightgrey?style=flat-square">
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#schnellstart">Schnellstart</a> ·
  <a href="#payout-api">Payout API</a> ·
  <a href="#embedded-checkout--rbankcheckout-sdk">Checkout SDK</a> ·
  <a href="#apple-wallet">Apple Wallet</a> ·
  <a href="#deployment">Deployment</a>
</p>

---

> **Kurz gesagt:** RBank ist eine vollständige, selbst gehostete Banking-Anwendung: Kundinnen verwalten Girokonto, Festgeld, AirCoin und Karten; Händler nehmen Zahlungen über ein eigenes Gateway an und zahlen Auszahlungen per API aus. Alles läuft als Cloudflare Worker – ohne eigenen Server.

**Live:** [rbank.sdtoll.de](https://rbank.sdtoll.de) · **Demo:** [`/demos`](https://rbank.sdtoll.de/demos)

## Features

### Kunden

- Dashboard mit Guthabenübersicht und Transaktionshistorie
- Peer-to-Peer-Überweisungen zwischen Kunden
- **AirCoin** – internes Krypto-Guthaben
- **Festgeld** – Festgeldkonten mit automatischer Zinsberechnung
- **Spendenboxen** – öffentliche Spendenseiten erstellen und verwalten
- PIN-basierte Transaktionsfreigabe mit Rate-Limiting und Lockout-Schutz
- QR-Code-Zahlungsscanner mit RBank-Payloads (`RBANK:PAY:<userId>`) – keine URL-Links
- **Händler-QR-Code** – auf der „Zahlung“-Seite kann jeder Kunde einen QR-Code erzeugen, den andere RBank-Nutzer scannen, um Geld zu senden (Betrag + PIN, kein Redirect)
- Empfängersuche nach Name, Kundennummer oder E-Mail im Überweisungsflow
- **Kredite & Überziehung** – Kreditverwaltung, Raten und Überziehungszinsen
- PWA-Support (offline, installierbar)
- **Family Card / Apple Wallet** – personalisierte digitale Bankkarte als Apple-Wallet-Pass mit Live-Guthaben, signierten Deep Links und Push-Updates

### Admin

- Vollständige Kundenverwaltung (anlegen, auflisten, Transaktionen)
- Manuelle Ein- und Auszahlungen
- Festgeldverwaltung und vorzeitige Auszahlung
- Händlerverwaltung (CRUD, API-Zugangsdaten, Webhook-Konfiguration)
- Payment-Session-Monitoring und Refunds
- AirCoin-Guthabenverwaltung
- Sperren von Kunden (der Wallet-Pass zeigt danach **Gesperrt**)

### Händler-Zahlungsgateway (rbank-pay)

- Payment-Sessions per API erstellen
- Checkout-Flow mit Bestätigungsseite
- Eingebettetes Self-Checkout für `*.sdtoll.de`-Subdomains
- Webhook-Benachrichtigungen (AES-256-GCM verschlüsselt)
- Refund-Support
- QR-Code-basierte Zahlungen

## Technologie-Stack

| Layer | Technologie |
| --- | --- |
| Framework | vinext 1.3 (Next.js-kompatibler App Router) auf Vite 8 |
| UI | React 19.3, Tailwind CSS 3.4, Radix UI |
| Sprache | TypeScript |
| Datenbank | PostgreSQL (Neon serverless) |
| ORM | Prisma 6 mit Neon-Adapter |
| Auth | Stack Auth |
| Rate Limiting | Upstash Redis |
| Zahlungen | RBank Pay, RBankCheckout SDK |
| Deployment | Cloudflare Workers (`vinext-cloudflare` / `cf`) |
| PWA | Service Worker, Manifest, Splash-Screens |

### Architektur

```mermaid
flowchart LR
  K[Kund:in] --> UI[RBank Web-App]
  A[Admin] --> UI
  H[Händler-Shop] --> SDK[RBankCheckout SDK]
  SDK --> UI
  UI --> W[vinext auf Cloudflare Workers]
  W --> DB[(Neon PostgreSQL)]
  W --> SA[Stack Auth]
  W --> RL[Upstash Redis]
  W --> WH[Webhooks]
  UI --> AW[Apple Wallet / APNs]
```

## Voraussetzungen

- Node.js 20+ und pnpm
- PostgreSQL-Datenbank (Neon oder lokal)
- Stack-Auth-Projekt (kostenlos)
- Upstash-Redis-Instanz (kostenlos)
- Optional: Apple-Developer-Zertifikate für Apple Wallet
- Optional: Cloudflare-Account für das Worker-Deployment

## Schnellstart

```bash
# 1. Repository klonen
git clone https://github.com/SupiDupiToll/rbank.git
cd rbank

# 2. Abhängigkeiten installieren
pnpm install

# 3. Umgebungsvariablen anlegen
cp .env.example .env
# Werte in .env eintragen

# 4. Datenbank migrieren und Seed-Daten laden
pnpm prisma:migrate
pnpm prisma:seed

# 5. Entwicklungsserver starten
pnpm dev
```

Die App läuft anschließend unter `http://localhost:3000`.

### Umgebungsvariablen

```env
DATABASE_URL="postgresql://..."
STACK_SECRET_SERVER_KEY="ssk_..."
RBANK_EMBED_CHECKOUT_KEY="shared-secret-for-embedded-checkout"
NEXT_PUBLIC_STACK_PUBLISHABLE_CLIENT_KEY="pck_..."
NEXT_PUBLIC_STACK_PROJECT_ID="..."
UPSTASH_REDIS_REST_URL="https://..."
UPSTASH_REDIS_REST_TOKEN="..."
STACK_ADMIN_EMAILS="admin@example.com"
```

Die vollständige Liste steht in [`.env.example`](./.env.example).

> Das eingebettete Checkout ist unter `/embed/pay/:token?key=...` erreichbar und erlaubt Framing standardmäßig nur von `https://*.sdtoll.de`. Für lokale Tests lässt sich `RBANK_EMBED_FRAME_ANCESTORS` in `next.config.ts` überschreiben (z. B. `http://localhost:3000`).

## Payout API

Händler können Geld von ihrem **Owner-Konto** an Kunden auszahlen – mit denselben Checkout-Zugangsdaten (`Authorization: Bearer <merchantId>:<merchantSecret>`). Der Betrag wird vom Owner-Konto des Händlers abgebucht und dem Girokonto des Kunden gutgeschrieben. Der Empfänger kann über die 8-stellige `customerId` **oder** per `email` adressiert werden.

| Endpoint | Beschreibung |
| --- | --- |
| `POST /api/payouts` | Auszahlung an einen Kunden erstellen (vom Owner-Konto abgebucht) |
| `GET /api/payouts` | Auszahlungen des Händlers auflisten (`?limit=` bis 200, Standard 50) |
| `GET /api/payouts/:id` | Eine einzelne Auszahlung abrufen |

### Auszahlung erstellen

```bash
curl -X POST https://rbank.sdtoll.de/api/payouts \
  -H "Authorization: Bearer $MERCHANT_ID:$MERCHANT_SECRET" \
  -H "Content-Type: application/json" \
  -d '{
    "amount": 2500,
    "currency": "EUR",
    "customerId": "12345678",
    "description": "Auslosung Gewinnspiel",
    "metadata": { "campaign": "summer-2026" },
    "idempotencyKey": "payout-42"
  }'
```

| Parameter | Typ | Beschreibung |
| --- | --- | --- |
| `amount` | `number` | Betrag in Cent (positiv, max. 100 000 000) |
| `currency` | `string` | `EUR` (einzige unterstützte Währung) |
| `customerId` | `string` | 8-stellige Kundennummer – genau eines von `customerId` / `email` ist erforderlich |
| `email` | `string` | E-Mail-Adresse des Empfängers (via Stack Auth aufgelöst) – genau eines von `customerId` / `email` ist erforderlich |
| `description` | `string` | Verwendungszweck auf beiden Kontoauszügen (max. 120 Zeichen) |
| `metadata` | `object` | Optionales Key-/Value-Metadata |
| `idempotencyKey` | `string` | Optionaler eindeutiger Key pro Händler; ein Replay liefert die ursprüngliche Auszahlung zurück, statt doppelt auszuzahlen |

Antwort (`201` bei neuer Auszahlung, `200` bei idempotentem Replay):

```json
{
  "id": "c...",
  "status": "COMPLETED",
  "amount": 2500,
  "currency": "EUR",
  "description": "Auslosung Gewinnspiel",
  "metadata": { "campaign": "summer-2026" },
  "merchantName": "RundiShop",
  "customerId": "12345678",
  "customerName": "Lisa Schmidt",
  "payoutDate": "2026-08-28T12:00:00.000Z",
  "createdAt": "2026-08-28T12:00:00.000Z",
  "outgoingTransactionId": "c...",
  "incomingTransactionId": "c..."
}
```

Fehler: `401` ungültige Zugangsdaten, `400` ungültige Eingabe / Selbstauszahlung, `404` Empfänger nicht gefunden, `422` kein Owner-Konto zugewiesen oder unzureichendes Guthaben.

## Embedded Checkout / RBankCheckout SDK

Für Host-Anwendungen gibt es das **RBankCheckout SDK** (`/rbank-checkout.js`, von RBank ausgeliefert). Statt das iframe direkt einzubetten, bindet die Host-Seite das SDK ein:

```html
<script src="https://rbank.example.com/rbank-checkout.js" defer></script>
<script>
  RBankCheckout.mount({
    token: "pay_...",
    key: "dein-embed-key", // RBANK_EMBED_CHECKOUT_KEY
    container: "#checkout",
    lazy: true, // iframe erst laden, wenn sichtbar
    onSuccess: function (result) { window.location.href = result.redirectUrl; },
  });
</script>
```

Vorteile:

- **Lazy geladenes iframe** – schnelle Ladezeit der Host-Seite
- **Auto-Sizing per `postMessage`**
- **PIN bleibt im RBank-iframe** – Sicherheitsgrenze nach dem Stripe-Elements-Prinzip

Vollständige Doku: [`sdk/README.md`](sdk/README.md) · Beispiel: [`sdk/example.html`](sdk/example.html)

## Apple Wallet

Jeder Kunde kann eine personalisierte digitale **Family Card** zu Apple Wallet hinzufügen. Der Pass zeigt Name, maskierte Kartennummer, Girokonto-Guthaben, AirCoin-Guthaben und Kartenstatus. Alle Werte werden bei Bedarf aus der Datenbank gerendert – das Backend bleibt die einzige Quelle der Wahrheit, Pass-Daten autorisieren keine Geldbewegungen.

### API

| Endpoint | Beschreibung |
| --- | --- |
| `POST /api/wallet/apple/create` | Erstellt (oder aktualisiert) den Apple-Wallet-Pass für den angemeldeten Kunden und liefert die signierte `.pkpass`-Datei |
| `POST /api/wallet/apple/update` | Berechnet die Pass-Daten neu und stößt Push-Updates für alle registrierten Geräte an |
| `POST /api/wallet/apple/revoke` | Widerruft den Pass. Geräte erhalten einen Push und entfernen den Pass (Webservice liefert danach `404`) |
| `GET /api/wallet/apple/status` | Liefert den Pass-Status (`ACTIVE` / `LOCKED` / `REVOKED` / `NONE`) und Metadaten |

### Apple-Wallet-Webservice

Die `webServiceURL` des Passes zeigt auf `${APP_URL}/api/wallet/apple/webservice/`. Apple ruft folgende Endpunkte auf:

| Endpoint | Zweck |
| --- | --- |
| `POST /api/wallet/apple/webservice/v1/devices/:id/registrations/:passType/:serial` | Gerät für Updates registrieren |
| `DELETE .../registrations/:passType/:serial` | Gerät abmelden |
| `GET /api/wallet/apple/webservice/v1/devices/:id/registrations/:passType` | Aktualisierte Seriennummern liefern |
| `GET /api/wallet/apple/webservice/v1/passes/:passType/:serial` | Aktuellen signierten Pass liefern |
| `POST /api/wallet/apple/webservice/v1/log` | Client-Meldungen loggen |

Aufrufe werden über den `authenticationToken` des Passes (nur der SHA-256-Hash wird gespeichert) und die Device Library Identifier authentifiziert – genau wie von Apple spezifiziert.

### Guthabenänderungen

Bei jeder Guthabenänderung (P2P-Überweisung, Checkout/Spende, Admin-Buchung, Kreditrückzahlung, Überziehungszinsen, Festgeld) wird der Wallet-Pass aktualisiert:

- Der Inhalts-Hash des Passes wird mit dem gespeicherten Hash verglichen; ohne Änderung wird kein Push gesendet.
- Bei Änderung geht ein APNs-Push an alle registrierten Geräte. Die Geräte holen den aktuellen Pass vom Webservice.
- Ohne APNs-Konfiguration aktualisiert sich der Pass weiterhin on demand, wenn das Gerät ihn anfragt.

### Konfiguration

| Variable | Erforderlich | Zweck |
| --- | --- | --- |
| `APPLE_WALLET_LINK_SECRET` | ja (Feature) | HMAC-Secret für signierte Deep Links |
| `APPLE_WALLET_CARD_SECRET` | ja (Feature) | Secret zur Ableitung der maskierten Kartennummer und des Pass-Auth-Tokens |
| `APPLE_WALLET_PASS_TYPE_IDENTIFIER` | nein | Pass-Type-ID, Standard `pass.com.rbank.familycard` |
| `APPLE_WALLET_TEAM_IDENTIFIER` | Produktion | Apple-Developer-Team-ID |
| `APPLE_WALLET_PASS_CERT_PATH` | Produktion | Pass-Signaturzertifikat (PEM) |
| `APPLE_WALLET_PASS_KEY_PATH` | Produktion | Privater Schlüssel des Zertifikats (PEM) |
| `APPLE_WALLET_PASS_CERT_PASSWORD` | Produktion | Passwort des privaten Schlüssels (falls verschlüsselt) |
| `APPLE_WALLET_WWDR_CERT_PATH` | Produktion | Apple Worldwide Developer Relations Certificate |
| `APPLE_APNS_*` | optional | APNs-Push-Updates (HTTP/2 + Token-Auth) |

> **Wichtig:** Ohne Pass-Signaturzertifikate werden Pässe **unsigniert** erzeugt (Entwicklungsmodus). Sie lassen sich herunterladen, aber **nicht** zu Apple Wallet hinzufügen. Für Produktion die Zertifikate konfigurieren.

> **Links im Pass:** Back Fields sind reiner Text. Ab iOS 27+ unterstützt Wallet *Featured Actions* (antippbare Links); mit `APPLE_WALLET_FEATURED_ACTIONS=1` aktivierbar. Die signierten Deep Links (`/wallet/entry/:token`) authentifizieren den aktuellen Benutzer per HMAC und leiten in den passenden Dashboard-Bereich.

### Sicherheit

- Wallet-Guthaben sind reine Anzeige; das Backend bleibt die einzige Quelle der Wahrheit.
- Keine vollständigen Kontonummern, Passwörter oder Secrets im Pass.
- Jeder Pass gehört genau einem Benutzer/Konto; Pässe können serverseitig widerrufen werden.
- Wenn ein Kunde gesperrt wird (Admin → Kunden → Sperren), zeigt der Pass **Gesperrt**.

## API-Übersicht

| Bereich | Routen |
| --- | --- |
| Kunden | `/api/customer/*` |
| Zahlungen | `/api/payments/*`, `/api/pay/*` |
| Auszahlungen | `/api/payouts/*` |
| Karten | `/api/cards/*` |
| Spendenboxen | `/api/donation-boxes/*` |
| Admin | `/api/admin/*` |
| Apple Wallet | `/api/wallet/apple/*` |

## Skripte

| Befehl | Beschreibung |
| --- | --- |
| `pnpm dev` | Entwicklungsserver starten (Vite, Port 3000) |
| `pnpm build` | Prisma-Client generieren + Produktions-Build |
| `pnpm start` | Produktions-Build lokal ansehen |
| `pnpm deploy` | Auf Cloudflare Workers deployen |
| `pnpm deploy:preview` | Preview-Deployment auf Cloudflare |
| `pnpm typecheck` | TypeScript prüfen |
| `pnpm lint` | ESLint ausführen |
| `pnpm prisma:generate` | Prisma-Client generieren |
| `pnpm prisma:migrate` | Datenbank-Migrationen ausführen |
| `pnpm prisma:seed` | Beispieldaten laden |
| `pnpm db:regen` | Datenbank zurücksetzen und neu seeden |

## Deployment

RBank wird als **Cloudflare Worker** betrieben. Die Worker-Konfiguration liegt in [`cloudflare.config.ts`](./cloudflare.config.ts); der Build läuft über Vite und `vinext-cloudflare`.

```bash
# Produktions-Build + Deployment
pnpm deploy

# Preview-Deployment
pnpm deploy:preview
```

Pflicht-Secrets im Worker:

- `DATABASE_URL`
- `STACK_SECRET_SERVER_KEY`

Weitere Werte (Upstash, Card, Embedded Checkout, Apple Wallet / APNs) werden optional über `process.env` gelesen und können als Worker-Secrets gesetzt werden. Öffentliche Werte wie `APP_URL` und die Stack-Auth-Client-Konfiguration liegen in [`lib/public-config.ts`](./lib/public-config.ts) bzw. in der Worker-Konfiguration.

> **Hinweis:** Die App nutzt Next.js-kompatible APIs (`next/navigation`, `next/server`, `next/font`), läuft aber über **vinext** auf Vite – nicht über den klassischen Next.js-Build. Bei Änderungen an Routing oder Server-Komponenten die vinext-Kompatibilität im Blick behalten.

## Lizenz

[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/legalcode.en)
