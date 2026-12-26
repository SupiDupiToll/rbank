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
