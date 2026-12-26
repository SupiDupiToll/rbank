# RBank für iOS

Native SwiftUI-App für den Kundenbereich von RBank. Sie bildet die Kundenfunktionen der Web-App ab und nutzt dieselbe API unter `https://rbank.sdtoll.de`.

## Voraussetzungen

- Xcode 15 oder neuer
- iOS 17.0 oder neuer (iPhone und iPad)
- Ein erreichbares RBank-Backend mit den unten genannten Erweiterungen
- Für einen Geräte-Build: ein eigenes Development Team in Xcode (Signing & Capabilities). Kein Sonder-Entitlement nötig.

## Start

1. `ios/RBank.xcodeproj` in Xcode öffnen.
2. Das Scheme **RBank** und einen Simulator (z. B. iPhone 16) wählen.
3. App starten (`⌘R`).
4. Für ein echtes Gerät unter **Signing & Capabilities** das Team wählen und die Bundle-ID `de.sdtoll.rbank` bei Bedarf anpassen.

Kein Xcode auf dem Build-Rechner? Das Projekt wurde in dieser Umgebung nicht mit `xcodebuild` gebaut. Geprüft wurden Swift-Syntax (`swiftc -parse`), die reine Rechen- und Parsing-Logik unter Linux sowie die Struktur des Xcode-Projekts.

## AltStore / SideStore

Jeder Build aus `.github/workflows/ios-unsigned-ipa.yml` wird als unsignierte IPA im rollierenden Release `ios-latest` veröffentlicht. Dazu erzeugt der Workflow eine AltStore-/SideStore-Quelle:

`https://github.com/SupiDupiToll/rbank/releases/download/ios-latest/altstore-source.json`

Diese URL in AltStore oder SideStore unter **Sources** hinzufügen. Die Quelle zeigt den neuesten Build; die Build-Nummer entspricht der GitHub-Run-Nummer. Die IPA ist unsigniert und wird von AltStore/SideStore mit der eigenen Apple-ID signiert. Passkeys funktionieren auch dort, weil die Anmeldung im Systembrowser-Kontext läuft. Für LiveContainer die IPA als Guest-App hinzufügen; die Anmeldung funktioniert ohne Multitask-Sonderoption.

## Funktionen

- **Anmeldung:** Die Stack-Auth-Anmeldung öffnet `/login?redirect=/auth/ios` in `ASWebAuthenticationSession` (Systembrowser-Kontext, ohne geteilte Safari-Cookies). Passkey, E-Mail und Passwort werden dort angeboten. Nach der Anmeldung leitet `/auth/ios` auf `rbank://auth/callback?code=…` um; die App tauscht den Einmalcode über `POST /api/ios/auth/exchange` gegen die Sitzungscookies. Die Cookies landen über `Set-Cookie` im `CookieStore` und werden für `URLSession`-Aufrufe als `Cookie`-Header verwendet. Sie liegen im Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
- **Zahlungs-PIN:** Nach der ersten Anmeldung ohne PIN führt die App durch das Einrichten einer 4- bis 6-stelligen PIN. Die PIN wird nie gespeichert.
- **Übersicht:** Gesamtvermögen (Girokonto + Festgeld − offene Kredite), Kontostände, AirCoin, letzte Aktivitäten und Schnellaktionen.
- **Überweisen:** Fünf Schritte mit Betrag/Währung (EUR oder AirCoin), Empfängersuche bzw. Auflösen nach Kundennummer/E-Mail, optionaler Notiz, Prüfung und PIN. Die Empfängersuche ist entprellt.
- **Zahlen:** QR-Scanner (AVFoundation), manuelle Code-Eingabe, persönlicher Zahlungscode zum Teilen/Kopieren, Zahlung an Empfänger und Händler-Checkout inklusive PIN und Fehlversuchen.
- **Verlauf:** Suche, Filter (Alle, Eingang, Ausgang, AirCoin) und Tagesgruppierung nativ über `List`, `searchable` und `ContentUnavailableView`.
- **Festgeld:** Übersicht, Detail mit Countdown, Verlängern und Auszahlen mit Bestätigung.
- **Kredite:** Übersicht, Kreditantrag in vier Schritten, Detail mit Tilgungsplan, Rate zahlen, vorzeitige Tilgung und Verlängerungsantrag.
- **Karte:** Karte beantragen über die geschützte Webansicht (`https://vvvpdvda1t.zite.so/`), Kartenanzeige, Guthaben aufladen mit PIN, VIMPay-Link.
- **Family Card:** Status, Salden, maskierte Kartennummer, Apple-Wallet-Pass erzeugen und über `PKAddPassesViewController` hinzufügen, Karte aktualisieren, widerrufen.
- **Händler:** Händlerauswahl, Kennzahlen und Rückerstattung mit Bestätigung.
- **Spendenboxen:** Erstellen, eigene Boxen verwalten (öffnen, Link kopieren, umbenennen, löschen) und Boxen anderer Kunden öffnen. Der Bereich erscheint nur, wenn die Einstellung aktiviert ist.
- **Mehr, Einstellungen, Support:** Kontodaten, Spendenboxen-Schalter, Kontoeinstellungen im Online-Banking, Abmelden mit Bestätigung, E-Mail- und Telefon-Support.

## Backend-Erweiterungen

Die App benötigt zwei additive Änderungen, die bereits im Repository liegen:

| Route | Änderung |
| --- | --- |
| `GET /api/customer/me` | Liefert zusätzlich `id`, `hasPin` und `showDonationBoxesList`. |
| `GET /api/customer/donation-boxes` | Neuer Handler, der alle aktiven Spendenboxen als `{ boxes }` zurückgibt. |

Ohne die neuen Felder bleibt die App teilweise nutzbar (sie verwendet dann Standardwerte), aber persönlicher QR-Code, PIN-Einrichtung und Spendenboxen funktionieren erst mit dem aktualisierten Backend. Die Web-App wurde nicht verändert.

## Architektur

```
ios/
├── RBank.xcodeproj
├── RBank/
│   ├── App/             RBankApp, AppModel, RootView mit den fünf Tabs
│   ├── Core/            API-Client, CookieStore, Fehler, Formatierung, Parser
│   ├── Models/          Decodierbare API-Modelle
│   ├── DesignSystem/    Theme, Komponenten, QR-Scanner, Safari- und Wallet-Sheets
│   └── Features/        Auth, Dashboard, Transfer, Payments, Transactions,
│                        Festgeld, Loans, Card, Merchants, DonationBoxes, More
├── RBankTests/          XCTest für reine Logik
└── DESIGN.md            Designsystem und Impeccable-Entscheidungen
```

- **Zustand:** iOS-17-Observation (`@Observable`) für `AppModel` und die Datenmodelle der einzelnen Bereiche. `AppModel.dataRevision` stößt andere Ansichten zum Neuladen an, wenn sich Salden oder Verträge geändert haben.
- **Netzwerk:** `RBankAPI` ist ein Actor. Mutationen senden `Origin` und `x-csrf-token` (Cookie `rbank-csrf`). HTTP 401 mit `remainingAttempts` oder `lockedUntil` wird als PIN-Ablehnung behandelt, nicht als abgelaufene Sitzung (der Checkout-Endpunkt nutzt dafür HTTP 401).
- **Sicherheit:** Keine PIN-Speicherung, keine Web-Wrapper-Hauptansicht, Sitzungscookies im Keychain, Kamera-Hinweis in der Info.plist, keine Zugangsdaten in Logs.

## Tests und Prüfungen

- `RBankTests/RBankLogicTests.swift`: `Money.parseCents`, Editierformat, Validatoren, Festgeld- und Kreditmathematik, QR-Nutzlasten, JSON-Decoding inklusive älterer Backend-Antworten und ISO-8601-Varianten.
- Xcode: `⌘U` bzw. `xcodebuild test -project ios/RBank.xcodeproj -scheme RBank -destination 'platform=iOS Simulator,name=iPhone 16'`.
- In dieser Linux-Umgebung wurden die reinen Swift-Dateien mit Swift 6.0.3 kompiliert und die Logikprüfungen erfolgreich ausgeführt. Ein vollständiger iOS-Build, UI-Tests und ein Lauf im Simulator waren nicht möglich.

## Hinweise

- **Passkey und LiveContainer:** `WKWebView` erlaubt WebAuthn nur mit Associated-Domains-Entitlement. In LiveContainer und bei Sideload-Signaturen wird dieses Entitlement nicht angewendet. Deshalb läuft die Anmeldung jetzt in `ASWebAuthenticationSession`: Dort funktionieren Passkeys ohne Entitlement, unabhängig vom Signing-Profil und auch in LiveContainer. Die App braucht dafür nur die Server-Routen `/auth/ios` und `POST /api/ios/auth/exchange` (im Repository enthalten, Backend muss neu deployt werden). `GET /.well-known/apple-app-site-association` bleibt optional für eine spätere native Passkey-Anbindung.
- **Apple Wallet:** `POST /api/wallet/apple/create` liefert `.pkpass`-Bytes. Ist der Pass auf dem Server nicht signiert (`X-Pass-Unsigned: 1`), zeigt die App einen Hinweis. Signierte Pässe benötigen die Wallet-Konfiguration auf dem Server. Das Hinzufügen eines Passes funktioniert ohne zusätzliches Entitlement, sofern der Pass gültig signiert ist.
- **Karte beantragen:** Der externe Kartenprozess läuft in `SFSafariViewController`. Nach dem Schließen und beim Zurückkehren in die App (Scene wird aktiv) lädt die Kartenansicht den Status neu.
- **Kontoeinstellungen:** E-Mail, Passwort und Anmeldemethoden werden über die Web-Kontoeinstellungen verwaltet; die App öffnet sie in einer Safari-Ansicht.
- **Abmelden:** Die App löscht die lokalen Sitzungscookies aus Keychain und `WKWebsiteDataStore`, den URL-Cache und den Profilzustand. Die Anmeldung nutzt keine geteilten Safari-Cookies, deshalb ist die nächste Anmeldung wieder frisch. Eine serverseitige Sitzung wird nicht separat widerrufen.
- **Bundle-ID und Signing:** `de.sdtoll.rbank`, automatische Signierung. Für den App Store sind Datenschutzangaben, ein eigenes App-Icon im Store-Format und die üblichen Review-Hinweise zu Banking-Apps nötig; das ist nicht Teil dieses Projekts.
