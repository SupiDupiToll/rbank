import SwiftUI

struct MerchantsView: View {
    @Environment(AppModel.self) private var appModel

    @State private var merchants: [Merchant] = []
    @State private var selectedMerchantId = ""
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var message: String?
    @State private var errorMessage: String?
    @State private var refundingToken: String?
    @State private var refundCandidate: MerchantSession?

    private var selectedMerchant: Merchant? {
        merchants.first(where: { $0.merchantId == selectedMerchantId }) ?? merchants.first
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                if isLoading && merchants.isEmpty {
                    LoadingCard(rows: 4)
                } else if let loadError, merchants.isEmpty {
                    ErrorStateView(message: loadError) {
                        Task { await loadMerchants() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else if merchants.isEmpty {
                    EmptyStateView(
                        icon: "storefront",
                        title: "Keine Händler",
                        message: "Dir sind noch keine Händler zugewiesen. Bitte wende dich an den Administrator."
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else if let merchant = selectedMerchant {
                    if let loadError {
                        MessageBanner(text: loadError, tone: .warning)
                    }
                    if let message {
                        MessageBanner(text: message, tone: .positive)
                    }
                    if let errorMessage {
                        MessageBanner(text: errorMessage, tone: .negative)
                    }

                    if merchants.count > 1 {
                        merchantPicker
                    }

                    merchantSummary(merchant)
                    sessionsSection(merchant)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Händler")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await loadMerchants()
        }
        .task {
            if merchants.isEmpty, loadError == nil {
                await loadMerchants()
            }
        }
        .confirmationDialog(
            "Zahlung zurückerstatten?",
            isPresented: Binding(
                get: { refundCandidate != nil },
                set: { if !$0 { refundCandidate = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Rückerstatten", role: .destructive) {
                if let candidate = refundCandidate {
                    Task { await refund(candidate) }
                }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            if let candidate = refundCandidate {
                Text("\(Money.euro(candidate.amount)) werden dem Kunden erstattet und deinem Händlerkonto belastet.")
            }
        }
    }

    private var merchantPicker: some View {
        SurfaceCard {
            Picker("Händler", selection: $selectedMerchantId) {
                ForEach(merchants) { merchant in
                    Text(merchant.name).tag(merchant.merchantId)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func merchantSummary(_ merchant: Merchant) -> some View {
        SurfaceCard(padding: 20) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 8) {
                    Text(merchant.name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                    Spacer(minLength: 8)
                    StatusChip(text: merchant.isActive ? "Aktiv" : "Inaktiv", tone: merchant.isActive ? .positive : .neutral)
                }

                Text("Händler-ID \(merchant.merchantId.prefix(8))…")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(Color.rbankSecondaryLabel)

                Text(Money.euro(merchant.totalVolumeCents))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 4)
                Text("Gesamtvolumen aus \(merchant.sessionCount) Zahlungen")
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)

                Divider()

                HStack(alignment: .top, spacing: 24) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Heute")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text(Money.euro(merchant.volumeTodayCents))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Dieser Monat")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text(Money.euro(merchant.volumeMonthCents))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                    }
                }
            }
        }
    }

    private func sessionsSection(_ merchant: Merchant) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Zahlungen")

            if merchant.sessions.isEmpty {
                SurfaceCard(padding: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Noch keine Zahlungen")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        Text("Sobald Kunden über deinen Händler-Checkout bezahlen, erscheinen die Zahlungen hier.")
                            .font(.subheadline)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else {
                SurfaceCard(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(merchant.sessions.enumerated()), id: \.element.id) { index, session in
                            sessionRow(session)
                            if index < merchant.sessions.count - 1 {
                                Divider().padding(.leading, 16)
                            }
                        }
                    }
                }
            }
        }
    }

    private func sessionRow(_ session: MerchantSession) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(session.description)
                            .font(.body.weight(.medium))
                            .foregroundStyle(Color.rbankLabel)
                            .fixedSize(horizontal: false, vertical: true)
                        StatusChip(text: session.status.label, tone: statusTone(session.status))
                    }
                    Text("\(session.customerLabel) · \(RBankFormat.dateTime(session.date))")
                        .font(.caption)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Text(Money.euro(session.amount))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
            }

            if session.status == .completed {
                Button {
                    refundCandidate = session
                } label: {
                    HStack(spacing: 6) {
                        if refundingToken == session.token {
                            ProgressView()
                                .controlSize(.small)
                                .tint(Color.rbankAccent)
                            Text("Wird erstattet…")
                        } else {
                            Image(systemName: "arrow.uturn.backward")
                                .accessibilityHidden(true)
                            Text("Rückerstatten")
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankAccent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(refundingToken != nil)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func statusTone(_ status: MerchantSessionStatus) -> RBankTone {
        switch status {
        case .completed: return .positive
        case .refunded: return .accent
        case .pending: return .warning
        case .cancelled, .expired: return .neutral
        }
    }

    private func loadMerchants() async {
        isLoading = true
        loadError = nil
        do {
            let loaded = try await appModel.api.merchants()
            merchants = loaded
            if selectedMerchantId.isEmpty || !loaded.contains(where: { $0.merchantId == selectedMerchantId }) {
                selectedMerchantId = loaded.first?.merchantId ?? ""
            }
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoading = false
    }

    private func refund(_ session: MerchantSession) async {
        guard refundingToken == nil else { return }
        refundCandidate = nil
        refundingToken = session.token
        message = nil
        errorMessage = nil
        defer { refundingToken = nil }

        do {
            try await appModel.api.refundMerchantPayment(token: session.token)
            message = "Rückerstattung ausgeführt."
            await loadMerchants()
            await appModel.refreshProfile()
            appModel.dataDidChange()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }
}
