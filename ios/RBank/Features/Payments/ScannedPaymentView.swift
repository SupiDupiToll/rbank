import SwiftUI

struct ScannedPaymentView: View {
    let target: ScannedPaymentTarget

    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss

    @State private var isLoading = true
    @State private var loadError: String?
    @State private var recipient: CustomerSuggestion?
    @State private var checkout: CheckoutSummary?

    @State private var amountText = ""
    @State private var pin = ""
    @State private var message: String?
    @State private var remainingAttempts: Int?
    @State private var isSubmitting = false
    @State private var didSucceed = false
    @State private var transactionReference: String?

    private let quickAmounts = [100, 200, 300]

    private var isCheckout: Bool {
        if case .checkout = target { return true }
        return false
    }

    private var navigationTitle: String {
        isCheckout ? "Checkout" : "Zahlung"
    }

    private var enteredCents: Int? {
        if let checkout { return checkout.amount }
        return Money.parseCents(amountText)
    }

    private var amountError: String? {
        guard !isCheckout else { return nil }
        guard let cents = enteredCents else {
            return amountText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : "Bitte einen gültigen Betrag eingeben."
        }
        guard cents > 0 else { return "Bitte einen gültigen Betrag eingeben." }
        guard cents <= 100_000_000 else { return "Der Betrag ist zu hoch." }
        guard cents <= appModel.user.balanceCents else { return "Der verfügbare Kontostand reicht nicht aus." }
        return nil
    }

    private var displayMessage: String? {
        guard let message else { return nil }
        if let remainingAttempts {
            return "\(message) Noch \(remainingAttempts) Versuche."
        }
        return message
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rbankGroupedBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if didSucceed {
                            successContent
                        } else if isLoading {
                            loadingContent
                        } else if let loadError {
                            ErrorStateView(message: loadError) {
                                Task { await load() }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                        } else {
                            paymentContent
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(didSucceed ? "Abschluss" : navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !didSucceed {
                        Button("Abbrechen") {
                            dismiss()
                        }
                        .disabled(isSubmitting)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if didSucceed {
                        Button("Fertig") {
                            dismiss()
                        }
                    }
                }
            }
            .rbankKeyboardDone()
        }
        .interactiveDismissDisabled(isSubmitting)
        .task {
            if recipient == nil, checkout == nil, loadError == nil {
                await load()
            }
        }
        .sensoryFeedback(.success, trigger: didSucceed)
    }

    // MARK: - Laden

    private var loadingContent: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(Color.rbankAccent)
            Text("Zahlung wird geladen…")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 56)
    }

    private func load() async {
        isLoading = true
        loadError = nil
        do {
            switch target {
            case let .recipient(userId):
                recipient = try await appModel.api.checkoutRecipient(userId: userId)
            case let .checkout(token):
                checkout = try await appModel.api.checkoutSummary(token: token)
            }
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoading = false
    }

    // MARK: - Inhalt

    @ViewBuilder
    private var paymentContent: some View {
        if let checkout {
            checkoutContent(checkout)
        } else if let recipient {
            recipientContent(recipient)
        }
    }

    private func recipientContent(_ recipient: CustomerSuggestion) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Zahlung an \(recipient.displayName)")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Kundennummer \(recipient.customerId)")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Betrag")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                AmountField(title: "Betrag in Euro", currencyLabel: "€", text: $amountText)
                    .onChange(of: amountText) { _, _ in
                        message = nil
                        remainingAttempts = nil
                    }
            }

            HStack(spacing: 10) {
                ForEach(quickAmounts, id: \.self) { cents in
                    Button(Money.euro(cents)) {
                        amountText = Money.editableInput(cents)
                        message = nil
                        remainingAttempts = nil
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankAccent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(Color.rbankAccent.opacity(0.12)))
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Schnellbeträge")

            SurfaceCard {
                InfoRow(label: "Verfügbar", value: Money.euro(max(0, appModel.user.balanceCents)))
            }

            if let amountError {
                MessageBanner(text: amountError, tone: .warning)
            }

            pinSection
            submitSection
        }
    }

    private func checkoutContent(_ checkout: CheckoutSummary) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text(checkout.donationBoxName != nil ? "Spende an \(checkout.payeeName)" : "Bezahlung bei \(checkout.merchantName)")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Text(checkout.description)
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SurfaceCard {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Betrag")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    Text(Money.euro(checkout.amount))
                        .font(.system(.largeTitle, design: .default, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(Color.rbankLabel)
                    Divider()
                    InfoRow(label: "Empfänger", value: checkout.payeeName)
                    if let box = checkout.donationBoxName {
                        InfoRow(label: "Spendenbox", value: box)
                    }
                    InfoRow(label: "Gültig bis", value: RBankFormat.dateTime(checkout.expiresAt))
                }
            }

            if checkout.status != .pending {
                MessageBanner(text: checkout.status.unavailableMessage, tone: .warning)
                Button("Schließen") {
                    dismiss()
                }
                .rbankPrimaryButton()
            } else {
                pinSection
                submitSection
                Text("Die Zahlung wird direkt in RBank abgeschlossen. Es erfolgt keine Weiterleitung zum Shop.")
                    .font(.footnote)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var pinSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Mit PIN bestätigen")
                    .font(.headline)
                    .foregroundStyle(Color.rbankLabel)
                Text("Gib deine 4- bis 6-stellige Zahlungs-PIN ein.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            PinField(title: "PIN eingeben", pin: $pin)
                .onChange(of: pin) { _, _ in
                    message = nil
                    remainingAttempts = nil
                }

            if let displayMessage {
                MessageBanner(text: displayMessage, tone: .negative)
            }
        }
    }

    private var submitSection: some View {
        Button {
            Task { await submit() }
        } label: {
            if isSubmitting {
                HStack(spacing: 10) {
                    ProgressView()
                        .tint(Color.rbankOnAccent)
                    Text("Zahlung wird geprüft…")
                }
            } else {
                Text("Zahlung bestätigen")
            }
        }
        .rbankPrimaryButton()
        .disabled(isSubmitting || !RBankValidators.isPIN(pin) || amountError != nil || enteredCents == nil)
    }

    // MARK: - Erfolg

    private var successContent: some View {
        VStack(spacing: 20) {
            IconBadge(systemName: "checkmark.circle.fill", tint: .rbankPositive, size: 72)

            VStack(spacing: 8) {
                Text("Zahlung erfolgreich")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                if let checkout {
                    Text("\(Money.euro(checkout.amount)) wurde an \(checkout.payeeName) überwiesen.")
                        .font(.body)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .multilineTextAlignment(.center)
                } else if let recipient, let cents = enteredCents {
                    Text("\(Money.euro(cents)) wurde an \(recipient.displayName) überwiesen.")
                        .font(.body)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .multilineTextAlignment(.center)
                }
            }

            if let transactionReference, !transactionReference.isEmpty {
                SurfaceCard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Referenz")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text(transactionReference)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(Color.rbankLabel)
                            .textSelection(.enabled)
                    }
                }
            }

            Button("Fertig") {
                dismiss()
            }
            .rbankPrimaryButton()
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
    }

    // MARK: - Absenden

    private func submit() async {
        guard RBankValidators.isPIN(pin) else {
            message = "Bitte die 4- bis 6-stellige PIN eingeben."
            return
        }
        if !isCheckout, amountError != nil {
            message = amountError
            return
        }
        guard let cents = enteredCents, cents > 0 else {
            message = "Bitte einen gültigen Betrag eingeben."
            return
        }

        isSubmitting = true
        message = nil
        remainingAttempts = nil
        defer { isSubmitting = false }

        do {
            switch target {
            case let .recipient(userId):
                let result = try await appModel.api.payRecipient(
                    recipientUserId: userId,
                    amountCents: cents,
                    pin: pin
                )
                transactionReference = result.transferId
            case let .checkout(token):
                let result = try await appModel.api.confirmCheckout(token: token, pin: pin)
                transactionReference = result.transactionId
            }
            pin = ""
            didSucceed = true
            await appModel.refreshProfile()
            appModel.dataDidChange()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            message = error.rbankMessage
            remainingAttempts = error.rbankRemainingAttempts
        }
    }
}
