import PassKit
import SwiftUI

struct CardView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var card: BankCard?
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var amountText = ""
    @State private var pin = ""
    @State private var message: String?
    @State private var successMessage: String?
    @State private var isSubmitting = false
    @State private var externalURL: ExternalURL?

    private var amountCents: Int? { Money.parseCents(amountText) }
    private var amountError: String? {
        guard let cents = amountCents else {
            return amountText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : "Bitte einen gültigen Betrag eingeben."
        }
        guard cents > 0 else { return "Bitte einen gültigen Betrag eingeben." }
        guard cents <= 100_000_000 else { return "Der Betrag ist zu hoch." }
        guard cents <= appModel.user.balanceCents else { return "Der verfügbare Kontostand reicht nicht aus." }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if isLoading && card == nil {
                    LoadingCard(rows: 3)
                } else if let loadError, card == nil {
                    ErrorStateView(message: loadError) {
                        Task { await loadCard() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else if let card, card.status == .active {
                    if let loadError {
                        MessageBanner(text: loadError, tone: .warning)
                    }
                    activeContent(card)
                } else {
                    if let loadError {
                        MessageBanner(text: loadError, tone: .warning)
                    }
                    applicationContent(card)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Karte")
        .navigationBarTitleDisplayMode(.large)
        .rbankKeyboardDone()
        .refreshable {
            await loadCard()
        }
        .task {
            if card == nil, loadError == nil {
                await loadCard()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active, card != nil {
                Task { await loadCard() }
            }
        }
        .sheet(item: $externalURL, onDismiss: {
            Task { await loadCard() }
        }) { item in
            SafariSheet(url: item.url)
                .ignoresSafeArea()
        }
    }

    // MARK: - Aktive Karte

    @ViewBuilder
    private func activeContent(_ card: BankCard) -> some View {
        cardVisual(card)

        NavigationLink {
            FamilyCardView()
        } label: {
            HStack(spacing: 12) {
                IconBadge(systemName: "wallet.pass.fill", size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Family Card & Apple Wallet")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                    Text("Digitale Karte mit Live-Guthaben in Apple Wallet")
                        .font(.caption)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.rbankTertiaryLabel)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.rbankSurface)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)

        SurfaceCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(systemName: "wave.3.right", tint: .rbankAccent, size: 44)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Karte verwalten")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        Text("Öffne die VIMPay App, um deine Karte zu verwalten.")
                            .font(.subheadline)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Button {
                    openVimpay()
                } label: {
                    Label("Zur VIMPay App", systemImage: "arrow.up.right.square")
                }
                .rbankSecondaryButton()
            }
        }

        topUpSection(card)
    }

    private func cardVisual(_ card: BankCard) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(RBankGradients.card)

            RBankGradients.navyGlow
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("RBank")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                        Text("Prepaid Mastercard")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.68))
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color(hex: 0x63E2B5))
                            .frame(width: 7, height: 7)
                        Text(card.status.label)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.16)))
                }

                Text("Kartenguthaben")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.66))
                    .padding(.top, 28)
                Text(Money.euro(card.balanceCents))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 3)

                Spacer(minLength: 18)

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("•••• •••• •••• \(card.cardLastFour ?? "••••")")
                            .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                            .foregroundStyle(.white)
                            .accessibilityLabel("Kartennummer endet auf \(card.cardLastFour ?? "unbekannt")")
                        if let phone = card.phoneNumber {
                            Text(phone)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.68))
                        }
                    }
                    Spacer()
                    Image(systemName: "wave.3.right")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(.white.opacity(0.78))
                        .accessibilityHidden(true)
                }
            }
            .padding(20)
        }
        .frame(minHeight: 220)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func topUpSection(_ card: BankCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Kartenguthaben aufladen")

            SurfaceCard(padding: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Der Betrag wird von deinem Girokonto abgebucht und deiner Karte sofort gutgeschrieben.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)

                    if let message {
                        MessageBanner(text: message, tone: .negative)
                    }
                    if let successMessage {
                        MessageBanner(text: successMessage, tone: .positive)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Betrag")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        AmountField(title: "Aufladebetrag in Euro", currencyLabel: "€", text: $amountText)
                            .onChange(of: amountText) { _, _ in
                                message = nil
                                successMessage = nil
                            }
                    }

                    InfoRow(
                        label: "Verfügbar auf dem Girokonto",
                        value: Money.euro(max(0, appModel.user.balanceCents))
                    )

                    if let amountError {
                        MessageBanner(text: amountError, tone: .warning)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Deine PIN")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        PinField(title: "PIN eingeben", pin: $pin)
                    }

                    Button {
                        Task { await topUp(card) }
                    } label: {
                        if isSubmitting {
                            HStack(spacing: 10) {
                                ProgressView()
                                    .tint(Color.rbankOnAccent)
                                Text("Karte wird aufgeladen…")
                            }
                        } else {
                            Text("Karte aufladen")
                        }
                    }
                    .rbankPrimaryButton()
                    .disabled(
                        isSubmitting
                            || !RBankValidators.isPIN(pin)
                            || (amountCents ?? 0) <= 0
                            || amountError != nil
                    )
                }
            }
        }
    }

    // MARK: - Karte beantragen

    @ViewBuilder
    private func applicationContent(_ card: BankCard?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Deine RBank-Karte")
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.rbankLabel)
            if let card {
                StatusChip(text: card.status.label, tone: .warning)
                    .padding(.top, 4)
            }
            Text("Beantrage deine Prepaid Mastercard und lade danach Guthaben direkt in der App auf.")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }

        SurfaceCard(padding: 20) {
            VStack(alignment: .leading, spacing: 16) {
                IconBadge(systemName: "creditcard.fill", tint: .rbankAccent, size: 56)
                Text("Karte beantragen")
                    .font(.headline)
                    .foregroundStyle(Color.rbankLabel)
                Text("Die Beantragung läuft über unseren Kartenpartner in einer geschützten Webansicht. Kehre danach in die App zurück, um deine Karte zu verwalten.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    externalURL = ExternalURL(url: AppConfig.cardApplicationURL)
                } label: {
                    Label(card == nil ? "Karte beantragen" : "Antrag fortsetzen", systemImage: "arrow.up.right.square")
                }
                .rbankPrimaryButton()

                Button {
                    Task { await loadCard() }
                } label: {
                    Label("Status prüfen", systemImage: "arrow.clockwise")
                }
                .rbankSecondaryButton()
            }
        }

        Text("Sobald deine Karte aktiviert ist, erscheint sie hier mit Kartennummer und Guthaben.")
            .font(.footnote)
            .foregroundStyle(Color.rbankSecondaryLabel)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Logik

    private func loadCard() async {
        isLoading = true
        loadError = nil
        do {
            card = try await appModel.api.card()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoading = false
    }

    private func topUp(_ existing: BankCard) async {
        guard let cents = amountCents, cents > 0, amountError == nil else {
            message = amountError ?? "Bitte einen gültigen Betrag eingeben."
            return
        }
        guard RBankValidators.isPIN(pin) else {
            message = "Bitte die 4- bis 6-stellige PIN eingeben."
            return
        }

        isSubmitting = true
        message = nil
        successMessage = nil
        defer { isSubmitting = false }

        do {
            let updated = try await appModel.api.topUpCard(amountCents: cents, pin: pin)
            card = BankCard(
                id: updated.id ?? existing.id,
                status: updated.status,
                email: updated.email ?? existing.email,
                phoneNumber: updated.phoneNumber ?? existing.phoneNumber,
                cardLastFour: updated.cardLastFour ?? existing.cardLastFour,
                balanceCents: updated.balanceCents,
                activatedAt: updated.activatedAt ?? existing.activatedAt,
                createdAt: updated.createdAt ?? existing.createdAt
            )
            amountText = ""
            pin = ""
            successMessage = "Kartenguthaben um \(Money.euro(cents)) aufgeladen."
            await appModel.refreshProfile()
            appModel.dataDidChange()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            var text = error.rbankMessage
            if let remaining = error.rbankRemainingAttempts {
                text += " Noch \(remaining) Versuche."
            }
            message = text
        }
    }

    private func openVimpay() {
        let key = "vimpayShortcutOpened"
        if !UserDefaults.standard.bool(forKey: key) {
            UserDefaults.standard.set(true, forKey: key)
            openURL(AppConfig.vimpayShortcutURL)
        } else {
            openURL(AppConfig.vimpayRunURL)
        }
    }
}

// MARK: - Family Card und Apple Wallet

private enum WalletBusyAction {
    case create
    case update
    case revoke
}

struct FamilyCardView: View {
    @Environment(AppModel.self) private var appModel

    @State private var status: WalletPassStatus = .none
    @State private var passInfo: WalletPassInfo?
    @State private var hasLoadedStatus = false
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var message: String?
    @State private var infoMessage: String?
    @State private var busyAction: WalletBusyAction?
    @State private var passSheetItem: PassSheetItem?
    @State private var showRevokeConfirmation = false

    private var statusDotColor: Color {
        switch status {
        case .active: return Color(hex: 0x63E2B5)
        case .locked: return Color(hex: 0xFFC56B)
        case .revoked: return Color(hex: 0xFF8A80)
        case .none: return Color.white.opacity(0.55)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if isLoading && !hasLoadedStatus {
                    LoadingCard(rows: 3)
                } else if let loadError, !hasLoadedStatus {
                    ErrorStateView(message: loadError) {
                        Task { await loadStatus() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else {
                    familyCard

                    if let loadError {
                        MessageBanner(text: loadError, tone: .warning)
                    }
                    if let message {
                        MessageBanner(text: message, tone: .negative)
                    }
                    if let infoMessage {
                        MessageBanner(text: infoMessage, tone: .positive)
                    }

                    actionSection

                    Text("Die angezeigten Salden dienen nur der Anzeige. Maßgeblich ist immer der Kontostand im Online-Banking.")
                        .font(.footnote)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Family Card")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await loadStatus()
        }
        .task {
            if !hasLoadedStatus {
                await loadStatus()
            }
        }
        .confirmationDialog(
            "Family Card widerrufen?",
            isPresented: $showRevokeConfirmation,
            titleVisibility: .visible
        ) {
            Button("Widerrufen", role: .destructive) {
                Task { await revokePass() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der Pass auf deinen Geräten wird ungültig und aus Apple Wallet entfernt.")
        }
        .sheet(item: $passSheetItem, onDismiss: {
            Task { await loadStatus() }
        }) { item in
            AddPassesView(pass: item.pass) {
                passSheetItem = nil
            }
            .ignoresSafeArea()
        }
    }

    // MARK: Kartenansicht

    private var familyCard: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(RBankGradients.familyCard)

            RBankGradients.navyGlow
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("RBank")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                        Text("Family Card")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(statusDotColor)
                            .frame(width: 7, height: 7)
                        Text(status.label)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white.opacity(0.16)))
                }

                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Girokonto")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.66))
                        Text(Money.euro(appModel.user.balanceCents))
                            .font(.system(.title2, design: .default, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("AirCoin")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.66))
                        Text(Money.air(appModel.user.airBalance))
                            .font(.system(.title2, design: .default, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 26)

                Spacer(minLength: 22)

                HStack(alignment: .bottom) {
                    Text("•••• \(passInfo?.cardLastFour ?? "••••")")
                        .font(.system(.body, design: .monospaced, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "wave.3.right")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(.white.opacity(0.78))
                        .accessibilityHidden(true)
                }
            }
            .padding(20)
        }
        .frame(minHeight: 220)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Family Card, Status \(status.label), Girokonto \(Money.euro(appModel.user.balanceCents)), AirCoin \(Money.air(appModel.user.airBalance))")
    }

    // MARK: Aktionen

    @ViewBuilder
    private var actionSection: some View {
        VStack(spacing: 12) {
            statusExplanation

            Button {
                Task { await createPass() }
            } label: {
                busyLabel(
                    title: status == .none || status == .revoked ? "Zu Apple Wallet hinzufügen" : "In Apple Wallet öffnen",
                    icon: "wallet.pass",
                    busy: busyAction == .create,
                    busyText: "Pass wird erstellt…",
                    onAccent: true
                )
            }
            .rbankPrimaryButton()
            .disabled(busyAction != nil)

            if status == .active || status == .locked {
                Button {
                    Task { await updatePass() }
                } label: {
                    busyLabel(
                        title: "Karte aktualisieren",
                        icon: "arrow.clockwise",
                        busy: busyAction == .update,
                        busyText: "Aktualisiere…",
                        onAccent: false
                    )
                }
                .rbankSecondaryButton()
                .disabled(busyAction != nil)

                Button(role: .destructive) {
                    showRevokeConfirmation = true
                } label: {
                    if busyAction == .revoke {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(Color.rbankNegative)
                            Text("Wird widerrufen…")
                        }
                    } else {
                        Label("Family Card widerrufen", systemImage: "xmark.circle")
                    }
                }
                .rbankDestructiveButton()
                .disabled(busyAction != nil)
            }
        }
    }

    @ViewBuilder
    private var statusExplanation: some View {
        switch status {
        case .none:
            Text("Füge deine Family Card zu Apple Wallet hinzu. Der Pass zeigt dein Guthaben und deine maskierte Kartennummer.")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        case .active:
            Text("Deine Family Card ist aktiv. Guthabenänderungen werden automatisch als Push-Update an deine Geräte gesendet.")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        case .locked:
            Text("Deine Family Card ist gesperrt. Der Pass zeigt diesen Status an, bis die Sperre aufgehoben wird.")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        case .revoked:
            Text("Die Family Card wurde widerrufen. Du kannst jederzeit einen neuen Pass zu Apple Wallet hinzufügen.")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func busyLabel(
        title: String,
        icon: String,
        busy: Bool,
        busyText: String,
        onAccent: Bool
    ) -> some View {
        if busy {
            HStack(spacing: 10) {
                ProgressView()
                    .tint(onAccent ? Color.rbankOnAccent : Color.rbankAccent)
                Text(busyText)
            }
        } else {
            Label(title, systemImage: icon)
        }
    }

    // MARK: Wallet-Aufrufe

    private func loadStatus() async {
        isLoading = true
        loadError = nil
        do {
            let response = try await appModel.api.walletStatus()
            status = response.status
            passInfo = response.pass
            hasLoadedStatus = true
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoading = false
    }

    private func createPass() async {
        guard busyAction == nil else { return }
        busyAction = .create
        message = nil
        infoMessage = nil
        defer { busyAction = nil }

        do {
            let creation = try await appModel.api.createWalletPass()
            if creation.unsigned {
                message = "Der Pass wurde erzeugt, ist aber nicht signiert. Apple Wallet akzeptiert nur signierte Pässe. Bitte die Pass-Signatur auf dem Server einrichten."
            } else {
                do {
                    let pass = try PKPass(data: creation.data)
                    passSheetItem = PassSheetItem(pass: pass)
                } catch {
                    message = "Der Wallet-Pass konnte nicht geöffnet werden. Bitte versuche es erneut."
                }
            }
            await loadStatus()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            message = error.rbankMessage
        }
    }

    private func updatePass() async {
        guard busyAction == nil else { return }
        busyAction = .update
        message = nil
        infoMessage = nil
        defer { busyAction = nil }

        do {
            let response = try await appModel.api.updateWalletPass()
            if response.pushedDevices > 0 {
                infoMessage = "Karte wird auf \(response.pushedDevices) Geräten aktualisiert."
            } else {
                infoMessage = "Karte wurde aktualisiert. Geräte laden den neuen Stand beim nächsten Öffnen."
            }
            await loadStatus()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            message = error.rbankMessage
        }
    }

    private func revokePass() async {
        guard busyAction == nil else { return }
        busyAction = .revoke
        message = nil
        infoMessage = nil
        defer { busyAction = nil }

        do {
            try await appModel.api.revokeWalletPass()
            infoMessage = "Die Family Card wurde widerrufen."
            await loadStatus()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            message = error.rbankMessage
        }
    }
}
