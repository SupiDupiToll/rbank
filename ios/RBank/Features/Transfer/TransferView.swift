import SwiftUI

private enum TransferStep: Int, CaseIterable {
    case amount
    case recipient
    case note
    case review
    case pin

    var title: String {
        switch self {
        case .amount: return "Betrag"
        case .recipient: return "Empfänger"
        case .note: return "Notiz"
        case .review: return "Prüfen"
        case .pin: return "PIN"
        }
    }

    var next: TransferStep? {
        TransferStep(rawValue: rawValue + 1)
    }

    var previous: TransferStep? {
        TransferStep(rawValue: rawValue - 1)
    }
}

struct TransferView: View {
    @Environment(AppModel.self) private var appModel

    @State private var step: TransferStep = .amount
    @State private var currency: Currency = .eur
    @State private var amountText = ""
    @State private var recipientInput = ""
    @State private var suggestions: [CustomerSuggestion] = []
    @State private var resolvedRecipient: CustomerSuggestion?
    @State private var isSearching = false
    @State private var isResolving = false
    @State private var recipientError: String?
    @State private var note = ""
    @State private var pin = ""
    @State private var message: String?
    @State private var isSubmitting = false
    @State private var didSucceed = false
    @State private var completedAmount = 0
    @State private var completedCurrency: Currency = .eur
    @State private var completedRecipient = ""

    private var amountCents: Int? { Money.parseCents(amountText) }
    private var availableBalance: Int {
        currency == .eur ? appModel.user.balanceCents : appModel.user.airBalance
    }
    private var amountValidationMessage: String? {
        guard let cents = amountCents else {
            return amountText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : "Bitte einen gültigen Betrag eingeben."
        }
        guard cents > 0 else { return "Bitte einen gültigen Betrag eingeben." }
        guard cents <= 100_000_000 else { return "Der Betrag ist zu hoch." }
        guard cents <= availableBalance else { return "Der verfügbare Kontostand reicht nicht aus." }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if didSucceed {
                    successContent
                } else {
                    stepIndicator
                    if let message {
                        MessageBanner(text: message, tone: .negative)
                    }
                    stepContent
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Überweisen")
        .navigationBarTitleDisplayMode(.large)
        .rbankKeyboardDone()
        .task(id: recipientInput) {
            await updateRecipientState(for: recipientInput)
        }
        .onChange(of: currency) { _, _ in
            message = nil
        }
    }

    // MARK: - Schrittanzeige

    private var stepIndicator: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: Double(step.rawValue + 1), total: Double(TransferStep.allCases.count))
                .tint(Color.rbankAccent)
            Text("Schritt \(step.rawValue + 1) von \(TransferStep.allCases.count) · \(step.title)")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.rbankSecondaryLabel)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .amount:
            amountStep
        case .recipient:
            recipientStep
        case .note:
            noteStep
        case .review:
            reviewStep
        case .pin:
            pinStep
        }
    }

    // MARK: - Betrag

    private var amountStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Wie viel möchtest du senden?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Wähle Euro oder AirCoin und gib den Betrag ein.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            Picker("Währung", selection: $currency) {
                ForEach(Currency.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Währung")

            VStack(alignment: .leading, spacing: 8) {
                Text("Betrag")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                AmountField(
                    title: "Betrag in \(currency.title)",
                    currencyLabel: currency == .eur ? "€" : "AIR",
                    text: $amountText
                )
            }

            SurfaceCard {
                VStack(alignment: .leading, spacing: 12) {
                    InfoRow(
                        label: "Verfügbar",
                        value: Money.amount(max(0, availableBalance), currency: currency)
                    )
                    Button {
                        guard availableBalance > 0 else { return }
                        amountText = Money.editableInput(availableBalance)
                        message = nil
                    } label: {
                        Label("Gesamten Betrag einsetzen", systemImage: "arrow.up.to.line")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Color.rbankAccent)
                    .frame(minHeight: 44)
                    .disabled(availableBalance <= 0)
                }
            }

            if let amountValidationMessage {
                MessageBanner(text: amountValidationMessage, tone: .warning)
            }

            Button("Weiter") {
                message = nil
                guard amountValidationMessage == nil, (amountCents ?? 0) > 0 else {
                    message = amountValidationMessage ?? "Bitte einen gültigen Betrag eingeben."
                    return
                }
                hideKeyboard()
                step = .recipient
            }
            .rbankPrimaryButton()
            .disabled((amountCents ?? 0) <= 0 || amountValidationMessage != nil)
        }
    }

    // MARK: - Empfänger

    private var recipientStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("An wen soll das Geld gehen?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Suche nach Name, Kundennummer oder E-Mail-Adresse.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .accessibilityHidden(true)
                TextField("Name, Kundennummer oder E-Mail", text: $recipientInput)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.username)
                    .foregroundStyle(Color.rbankLabel)
                    .accessibilityLabel("Empfänger suchen")
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.rbankSurface)
            )

            if isResolving || isSearching {
                HStack(spacing: 10) {
                    ProgressView()
                        .tint(Color.rbankAccent)
                    Text(isResolving ? "Empfänger wird geprüft…" : "Kunden werden gesucht…")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                }
                .padding(.vertical, 4)
            }

            if let resolvedRecipient {
                MessageBanner(
                    text: "Empfänger: \(resolvedRecipient.displayName) · \(resolvedRecipient.customerId)",
                    tone: .positive
                )
            }

            if let recipientError {
                MessageBanner(text: recipientError, tone: .negative)
            }

            if !suggestions.isEmpty {
                SurfaceCard(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, suggestion in
                            Button {
                                selectSuggestion(suggestion)
                            } label: {
                                HStack(spacing: 12) {
                                    IconBadge(systemName: "person.fill", size: 36)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(suggestion.displayName)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(Color.rbankLabel)
                                        Text(suggestion.customerId)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundStyle(Color.rbankSecondaryLabel)
                                    }
                                    Spacer(minLength: 8)
                                    Image(systemName: "chevron.right")
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(Color.rbankTertiaryLabel)
                                        .accessibilityHidden(true)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .frame(minHeight: 56)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if index < suggestions.count - 1 {
                                Divider().padding(.leading, 62)
                            }
                        }
                    }
                }
            }

            if suggestions.isEmpty, recipientInput.trimmingCharacters(in: .whitespaces).count >= 2,
               resolvedRecipient == nil, recipientError == nil, !isSearching, !isResolving {
                Text("Kein Kunde gefunden. Prüfe Name, Kundennummer oder E-Mail.")
                    .font(.footnote)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            VStack(spacing: 10) {
                Button("Weiter") {
                    guard resolvedRecipient != nil else { return }
                    hideKeyboard()
                    message = nil
                    step = .note
                }
                .rbankPrimaryButton()
                .disabled(resolvedRecipient == nil || isResolving)

                Button("Zurück") {
                    message = nil
                    step = .amount
                }
                .rbankSecondaryButton()
            }
            .padding(.top, 4)
        }
    }

    // MARK: - Notiz

    private var noteStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Möchtest du etwas dazuschreiben?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Der Verwendungszweck ist optional und erscheint auf beiden Kontoauszügen.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Verwendungszweck (optional)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                TextField("z. B. Lunch, Geschenk, Rückzahlung", text: $note)
                    .foregroundStyle(Color.rbankLabel)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.rbankSurface)
                    )
                    .onChange(of: note) { _, newValue in
                        let limited = RBankValidators.limitedText(newValue, limit: 120)
                        if limited != newValue { note = limited }
                    }
                    .accessibilityLabel("Verwendungszweck")
                Text("\(note.count)/120")
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            HStack(spacing: 8) {
                noteSuggestion("Lunch")
                noteSuggestion("Geschenk")
                noteSuggestion("Rückzahlung")
            }

            VStack(spacing: 10) {
                Button("Weiter") {
                    hideKeyboard()
                    message = nil
                    step = .review
                }
                .rbankPrimaryButton()

                Button("Zurück") {
                    message = nil
                    step = .recipient
                }
                .rbankSecondaryButton()
            }
            .padding(.top, 4)
        }
    }

    private func noteSuggestion(_ value: String) -> some View {
        Button(value) {
            note = value
        }
        .font(.subheadline.weight(.medium))
        .foregroundStyle(Color.rbankAccent)
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
        .background(Capsule().fill(Color.rbankAccent.opacity(0.12)))
    }

    // MARK: - Prüfen

    private var reviewStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Alles korrekt?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Prüfe deine Angaben, bevor du die Überweisung mit PIN bestätigst.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            SurfaceCard {
                VStack(spacing: 16) {
                    InfoRow(label: "Betrag", value: enteredAmountLabel)
                    Divider()
                    InfoRow(
                        label: "Empfänger",
                        value: resolvedRecipient?.displayName ?? recipientInput
                    )
                    Divider()
                    InfoRow(
                        label: "Kundennummer",
                        value: resolvedRecipient?.customerId ?? "—"
                    )
                    Divider()
                    InfoRow(label: "Verwendungszweck", value: note.nonEmpty ?? "—")
                }
            }

            Button("Weiter zur PIN") {
                message = nil
                pin = ""
                step = .pin
            }
            .rbankPrimaryButton()

            Button("Zurück") {
                message = nil
                step = .note
            }
            .rbankSecondaryButton()
        }
    }

    // MARK: - PIN

    private var pinStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Mit PIN bestätigen")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Gib deine 4- bis 6-stellige Zahlungs-PIN ein.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            SurfaceCard {
                VStack(spacing: 14) {
                    Text(enteredAmountLabel)
                        .font(.system(.title, design: .default, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.rbankLabel)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Divider()
                    InfoRow(label: "An", value: resolvedRecipient?.displayName ?? recipientInput)
                    InfoRow(label: "Kundennummer", value: resolvedRecipient?.customerId ?? "—")
                    if let note = note.nonEmpty {
                        InfoRow(label: "Notiz", value: note)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Deine PIN")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                PinField(title: "PIN eingeben", pin: $pin)
            }

            Button {
                Task { await submitTransfer() }
            } label: {
                if isSubmitting {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(Color.rbankOnAccent)
                        Text("Überweisung wird geprüft…")
                    }
                } else {
                    Text("Überweisung bestätigen")
                }
            }
            .rbankPrimaryButton()
            .disabled(isSubmitting || !RBankValidators.isPIN(pin))

            Button("Zurück") {
                message = nil
                pin = ""
                step = .review
            }
            .rbankSecondaryButton()
            .disabled(isSubmitting)

            Text("RBank fragt deine PIN nur in der App ab – niemals am Telefon, per E-Mail oder SMS.")
                .font(.footnote)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Erfolg

    private var successContent: some View {
        VStack(spacing: 20) {
            IconBadge(systemName: "checkmark.circle.fill", tint: .rbankPositive, size: 72)

            VStack(spacing: 8) {
                Text("Überweisung ausgeführt")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("\(Money.amount(completedAmount, currency: completedCurrency)) an \(completedRecipient)")
                    .font(.body)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .multilineTextAlignment(.center)
            }

            SurfaceCard {
                InfoRow(label: "Empfänger", value: completedRecipient)
            }

            VStack(spacing: 10) {
                Button("Neue Überweisung") {
                    resetForm()
                }
                .rbankPrimaryButton()

                Button("Zum Verlauf") {
                    resetForm()
                    appModel.selectedTab = .activity
                }
                .rbankSecondaryButton()
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 36)
        .sensoryFeedback(.success, trigger: didSucceed)
    }

    // MARK: - Logik

    private var enteredAmountLabel: String {
        Money.amount(amountCents ?? 0, currency: currency)
    }

    private func selectSuggestion(_ suggestion: CustomerSuggestion) {
        hideKeyboard()
        suggestions = []
        recipientError = nil
        resolvedRecipient = suggestion
        recipientInput = suggestion.customerId
    }

    private func resetForm() {
        step = .amount
        currency = .eur
        amountText = ""
        recipientInput = ""
        suggestions = []
        resolvedRecipient = nil
        recipientError = nil
        note = ""
        pin = ""
        message = nil
        didSucceed = false
    }

    private func updateRecipientState(for rawInput: String) async {
        let normalized = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if resolvedRecipient?.customerId == normalized, !normalized.isEmpty {
            suggestions = []
            recipientError = nil
            isSearching = false
            isResolving = false
            return
        }
        resolvedRecipient = nil
        recipientError = nil
        suggestions = []
        isSearching = false
        isResolving = false

        guard normalized.count >= 2 else { return }

        let isCustomerId = RBankValidators.isCustomerId(normalized)
        let isEmail = RBankValidators.looksLikeEmail(normalized)

        if isCustomerId || isEmail {
            isResolving = true
            defer {
                if !Task.isCancelled { isResolving = false }
            }
            do {
                let resolved = try await appModel.api.resolveRecipient(normalized)
                guard !Task.isCancelled else { return }
                resolvedRecipient = resolved
            } catch {
                guard !Task.isCancelled else { return }
                if await appModel.handleSessionExpiry(error) { return }
                recipientError = error.rbankMessage
            }
            return
        }

        do {
            try await Task.sleep(nanoseconds: 250_000_000)
        } catch {
            return
        }
        guard !Task.isCancelled else { return }

        isSearching = true
        defer {
            if !Task.isCancelled { isSearching = false }
        }
        do {
            let results = try await appModel.api.searchCustomers(query: normalized)
            guard !Task.isCancelled else { return }
            suggestions = results
        } catch {
            guard !Task.isCancelled else { return }
            if await appModel.handleSessionExpiry(error) { return }
            recipientError = error.rbankMessage
        }
    }

    private func submitTransfer() async {
        guard let cents = amountCents, cents > 0 else {
            message = "Bitte einen gültigen Betrag eingeben."
            return
        }
        guard let recipient = resolvedRecipient else {
            message = "Bitte einen gültigen Empfänger angeben."
            return
        }
        guard RBankValidators.isPIN(pin) else {
            message = "Bitte die 4- bis 6-stellige PIN eingeben."
            return
        }
        guard amountValidationMessage == nil else {
            message = amountValidationMessage
            return
        }

        isSubmitting = true
        message = nil
        defer { isSubmitting = false }

        do {
            try await appModel.api.transfer(
                recipientCustomerId: recipient.customerId,
                amountCents: cents,
                currency: currency,
                description: note,
                pin: pin
            )
            completedAmount = cents
            completedCurrency = currency
            completedRecipient = recipient.displayName
            pin = ""
            didSucceed = true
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
}
