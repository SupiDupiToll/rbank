# RBank iOS – Design und Impeccable-Entscheidungen

Dieses Dokument beschreibt, wie das Web-Designsystem „Aetheris Finance“ aus `design.md` für die native App übersetzt wurde und welche Impeccable-Regeln gelten.

## Haltung

- **Vertrauen vor Effekt.** Ruhige Flächen, klare Hierarchie, große Beträge und eine einzige kräftige Aktion pro Schritt.
- **Nativ zuerst.** `NavigationStack`, `TabView`, `List`, `Form`-artige Karten, `Stepper`, `Picker`, `ContentUnavailableView`, `ShareLink`, `confirmationDialog` und `alert` statt nachgebauter Web-Muster.
- **Eine Hand, ein Daumen.** Primäre Aktionen stehen unten in der Scrollfolge, Buttons sind mindestens 52 pt hoch, Zeilen und kompakte Aktionen mindestens 44 pt.
- **Marke nur dort, wo sie Bedeutung hat.** Navy-Verlauf und Cyan-Glanz erscheinen auf der Vermögens- und Kartenfläche. Formulare und Listen bleiben systemnah und ruhig.

## Farben

Semantische Systemfarben tragen Flächen und Text; Markenfarben sind Akzente.

| Rolle | Light | Dark | Verwendung |
| --- | --- | --- | --- |
| `rbankAccent` | `#0B4C78` | `#6AD8FF` | Primäraktionen, Links, Fokus |
| `rbankOnAccent` | `#FFFFFF` | `#042033` | Text auf Akzent |
| `rbankPositive` | `#0B6B54` | `#63E2B5` | Eingänge, Erfolg, „Aktiv“ |
| `rbankNegative` | `#B3261E` | `#FF8A80` | Fehler, Löschen, Widerrufen |
| Warnung | `#8A5300` | `#FFC56B` | Ausstehend, Fällig, Hinweise |
| Violett | `#580091` | `#D6A8FF` | Festgeld, Spendenboxen, AirCoin-Akzente |
| `rbankGroupedBackground` | System | System | Seitenhintergrund |
| `rbankSurface` | System | System | Karten und Zeilen |
| `rbankLabel` / `Secondary` / `Tertiary` | System | System | Text und Chevrons |
| `rbankFill` | System | System | Eingabefelder, Badges, Skeleton |

Markenfarben: Navy `#022448`, Navy Light `#1E3A5F`, Cyan `#5ED8FF`, Deep Teal `#006780`, Purple `#580091`, Gold `#D9B56E` (Gold wird nur sporadisch als Akzentfarbe des Web-Systems geführt und in der App nicht als Fläche verwendet).

### Verläufe

- `navy`: `#0A2D50 → #022448 → #071A33` für die Vermögensfläche.
- `navyGlow`: radialer Cyan-Glanz oben rechts, 36 % Deckkraft.
- `card`: `#1E3A5F → #022448 → #2A0A4A` für die physische Karte.
- `familyCard`: `#022448 → #12436B → #2B0B4D` für die Family Card.

Kartenflächen sind die einzigen starken Verläufe. Buttons, Banner und Chips nutzen flache, dynamische Töne (`RBankTone`), damit Dark Mode und Kontrast zuverlässig funktionieren.

## Typografie

- Systemschrift (SF Pro), keine eingebetteten Webfonts. Das Web nutzt Hanken Grotesk, Plus Jakarta Sans und JetBrains Mono; auf iOS bringen Systemschriften Dynamic Type, optimale Lesbarkeit und konsistente Zahlenbreiten.
- Große Beträge: `.largeTitle` mit `.bold` und `.monospacedDigit()`, `minimumScaleFactor`, damit lange Beträge nicht umbrechen.
- Abschnittstitel: `.title3.weight(.semibold)` (`RBankSectionTitle`).
- Zeilenlabel: `.body.weight(.medium)`, Metadaten `.caption` in `rbankSecondaryLabel`.
- Technische Werte (Kartennummer, Kundennummer, Referenz): `.monospaced` bzw. `.system(.caption, design: .monospaced)`.

## Abstände, Radien, Dichte

- Horizontaler Seitenrand: 20 pt. Standardabstand zwischen Blöcken: 22–24 pt, in Karten 12–16 pt.
- Radien: 12 pt Banner, 14 pt Buttons/Eingaben, 16 pt Karten und Zeilencontainer, 24 pt Hero- und Kartenflächen.
- Listen-Innenabstand: 16 pt horizontal, 12–14 pt vertikal, Zeilenhöhe mindestens 56–64 pt.
- Keine dekorativen Trennlinien außerhalb von Listen; in Karten werden `Divider` mit passendem linken Einzug verwendet.

## Komponenten

| Komponente | Verhalten |
| --- | --- |
| `SurfaceCard` | Einzige Kartenhülle: `rbankSurface`, 16 pt Radius, 16–20 pt Innenabstand. |
| `RBankSectionTitle` | Abschnittsüberschrift mit optionaler Textaktion (min. 44 pt). |
| `StatusChip` / `RBankTone` | Status nie nur über Farbe: jeder Chip trägt Text und Ton. |
| `MessageBanner` | Inline-Fehler, Warnung, Erfolg oder Info mit SF-Symbol; kein Alert für normale Validierung. |
| `LoadingCard` | Skeleton mit `.redacted(reason: .placeholder)` und VoiceOver-Label „Inhalte werden geladen“. |
| `ContentUnavailableView` | Leere Zustände und Fehler mit klarer nächster Aktion. |
| `AmountField` | Große, zentrierte Zahleneingabe mit Währungslabel, `decimalPad`. |
| `PinField` | `SecureField`, Ziffernfilter, 4–6 Stellen, niemals vorbelegt. |
| `IconBadge` | SF-Symbol in getöntem Kreis; dekorativ und für VoiceOver ausgeblendet. |
| Buttons | Primär (gefüllt), Sekundär (getönt), Destruktiv (rot getönt); alle 52 pt hoch mit Druck- und Disabled-Zustand. |

## Navigation und Informationsarchitektur

- Fünf Tabs: **Übersicht**, **Überweisen**, **Zahlen**, **Verlauf**, **Mehr**. Damit sind die häufigsten Aufgaben ein Tipp entfernt; alles andere liegt in „Mehr“.
- Jeder Tab hat einen eigenen `NavigationStack`; Unterbereiche werden gestapelt, nicht in neue Tab-Hierarchien verschachtelt.
- Überweisung und Kreditantrag sind Schrittfolgen mit Fortschrittsanzeige, klarer Zurück-Aktion und Prüfschritt vor der PIN.
- Schließen/Abbrechen steht bei Sheets oben links, Abschlussaktionen unten. Zerstörende Aktionen (Auszahlen, Tilgen, Widerrufen, Löschen, Abmelden) immer mit Bestätigungsdialog.
- Scanner und Kartenbeantragung sind Modalflächen, weil sie den aktuellen Kontext kurzzeitig ersetzen. Die Apple-Wallet-Passansicht kommt von PassKit.

## Motion und Haptik

- Standard-SwiftUI-Übergänge; keine eigenen Vollbild-Animationen.
- Druckfeedback über Button-Styles (leichte Skalierung, 0,15 s ease-out).
- Erfolgs-Haptik nach abgeschlossener Überweisung, Zahlung, Rate/Tilgung und Festgeld-Aktion.
- Ladezustände nutzen `ProgressView` in der Aktion statt blockierender Overlays.

## Accessibility

- Dynamic Type durchgängig über Textstile; enge Zeilen nutzen `minimumScaleFactor` statt fester Größen.
- Alle Touch-Ziele mindestens 44 × 44 pt, primäre Buttons 52 pt.
- Zeilen sind als zusammenhängende Elemente (`accessibilityElement(children: .combine)`) beschriftet; Chevrons und Icons sind dekorativ ausgeblendet.
- Status und Fehler werden als Text genannt, nicht nur farbig markiert.
- Formulare haben explizite `accessibilityLabel`; Stepper haben Beschriftung und Wert.
- Dark Mode entsteht ausschließlich über semantische Systemfarben und `UIColor`-Trait-Resolver.

## Bildsprache

- App-Icon: Navy-Verlauf mit Cyan-Glanz, weißes Bankgebäude mit vier Säulen und Cyan-Punkt; programmatisch als 1024-px-PNG erzeugt, deckend und ohne Text.
- Kartenflächen zeigen Guthaben groß, Status als Chip und die maskierte Kartennummer in Monospace. Keine echten Kartennummern oder personenbezogenen Daten werden in der UI eingebettet.
- Glasmorphismus wird bewusst nicht nachgebaut; Tiefe entsteht durch Fläche, Abstand und wenige Schatten-freie Verläufe.

## Grenzen und offene Punkte

- Das Design wurde nicht im Simulator begutachtet. Abstände, Dynamic Type und Kontraste sollten nach dem ersten Xcode-Build auf Gerät und Simulator geprüft werden, besonders in der Karten- und Scanneransicht.
- Der Web-Chat im Support hat keine Entsprechung; die App nennt das ehrlich und bietet E-Mail und Telefon.
- Kontoeinstellungen (E-Mail, Passwort, Anmeldemethoden) öffnen die Webansicht, weil Stack Auth dafür keine native API in diesem Projekt bereitstellt.
