import Observation
import SwiftUI

@MainActor
@Observable
final class FestgeldModel {
    var accounts: [FestgeldAccount] = []
    var isLoading = true
    var errorMessage: String?
    private var hasLoaded = false

    func load(appModel: AppModel, force: Bool = false) async {
        guard appModel.isSignedIn else { return }
        guard force || !hasLoaded || errorMessage != nil else { return }
        await performLoad(appModel: appModel)
    }

    func refresh(appModel: AppModel) async {
        await performLoad(appModel: appModel)
    }

    private func performLoad(appModel: AppModel) async {
        isLoading = true
        errorMessage = nil
        do {
            accounts = try await appModel.api.festgeldAccounts()
            hasLoaded = true
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
        isLoading = false
    }
}

struct FestgeldListView: View {
    @Environment(AppModel.self) private var appModel
    @State private var model = FestgeldModel()

    private var openAccounts: [FestgeldAccount] {
        model.accounts.filter { $0.status != .paidOut }
    }
    private var totalAmount: Int {
        openAccounts.reduce(0) { $0 + $1.amount }
    }
    private var activeCount: Int {
        model.accounts.filter { $0.status == .active }.count
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                if model.isLoading && model.accounts.isEmpty {
                    LoadingCard(rows: 3)
                        .padding(.top, 4)
                } else if let errorMessage = model.errorMessage, model.accounts.isEmpty {
                    ErrorStateView(message: errorMessage) {
                        Task { await model.refresh(appModel: appModel) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else {
                    if let errorMessage = model.errorMessage {
                        MessageBanner(text: errorMessage, tone: .warning)
                    }

                    summaryCard

                    if model.accounts.isEmpty {
                        EmptyStateView(
                            icon: "chart.line.uptrend.xyaxis",
                            title: "Keine Festgeldkonten",
                            message: "Sobald du Festgeld anlegst, erscheint es hier mit Laufzeit und Zinsgutschrift."
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            RBankSectionTitle(title: "Konten")
                            SurfaceCard(padding: 0) {
                                VStack(spacing: 0) {
                                    ForEach(Array(model.accounts.enumerated()), id: \.element.id) { index, account in
                                        NavigationLink {
                                            FestgeldDetailView(accountId: account.id, model: model)
                                        } label: {
                                            FestgeldRow(account: account)
                                        }
                                        .buttonStyle(.plain)
                                        if index < model.accounts.count - 1 {
                                            Divider().padding(.leading, 16)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Festgeld")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await model.refresh(appModel: appModel)
        }
        .task(id: appModel.dataRevision) {
            await model.load(appModel: appModel, force: appModel.dataRevision > 0)
        }
    }

    private var summaryCard: some View {
        SurfaceCard(padding: 20) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    Label("Festgeld gesamt", systemImage: "chart.line.uptrend.xyaxis")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    Spacer(minLength: 8)
                    StatusChip(text: "\(activeCount) aktiv", tone: .purple)
                }

                Text(Money.euro(totalAmount))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                HStack(spacing: 28) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Anlagen insgesamt")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text("\(model.accounts.count)")
                            .font(.body.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Aktive Laufzeit")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text("\(activeCount)")
                            .font(.body.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                    }
                }
            }
        }
    }
}

private struct FestgeldRow: View {
    let account: FestgeldAccount

    private var tone: RBankTone {
        switch account.status {
        case .active: return .purple
        case .unlocked: return .accent
        case .paidOut: return .neutral
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(account.label)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                        .lineLimit(1)
                    StatusChip(text: account.status.label, tone: tone)
                }
                Text("\(RBankFormat.date(account.startDate)) – \(RBankFormat.date(account.endDate))")
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(RBankFormat.compactPercent(account.interestRate) + " Zins p. a.")
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Text(Money.euro(account.amount))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if account.status != .paidOut, account.interestCents > 0 {
                    Text("+\(Money.euro(account.interestCents))")
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.rbankPositive)
                }
            }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.rbankTertiaryLabel)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private enum FestgeldAction {
    case renew
    case payout
}

struct FestgeldDetailView: View {
    let accountId: String
    let model: FestgeldModel

    @Environment(AppModel.self) private var appModel
    @State private var pendingAction: FestgeldAction?
    @State private var message: String?
    @State private var errorMessage: String?
    @State private var showPayoutConfirmation = false
    @State private var successFeedback = 0

    private var account: FestgeldAccount? {
        model.accounts.first(where: { $0.id == accountId })
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                if let account {
                    detailContent(account)
                } else if model.isLoading {
                    LoadingCard(rows: 3)
                } else {
                    ErrorStateView(message: "Das Festgeldkonto wurde nicht gefunden.") {
                        Task { await model.refresh(appModel: appModel) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Festgeld-Detail")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await model.refresh(appModel: appModel)
        }
        .confirmationDialog(
            "Festgeld auszahlen?",
            isPresented: $showPayoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Auszahlen", role: .destructive) {
                Task { await perform(.payout) }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der Anlagebetrag von \(Money.euro(account?.amount ?? 0)) wird deinem Girokonto gutgeschrieben.")
        }
        .sensoryFeedback(.success, trigger: successFeedback)
    }

    @ViewBuilder
    private func detailContent(_ account: FestgeldAccount) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(account.label)
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.rbankLabel)
            HStack(spacing: 8) {
                StatusChip(text: account.status.label, tone: statusTone(account.status))
                Text("Festgeldkonto")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }
        }

        if let errorMessage {
            MessageBanner(text: errorMessage, tone: .negative)
        }
        if let message {
            MessageBanner(text: message, tone: .positive)
        }

        SurfaceCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Anlagebetrag")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                Text(Money.euro(account.amount))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                Divider()

                InfoRow(
                    label: "Zinsgutschrift",
                    value: "+\(Money.euro(account.interestCents))",
                    valueColor: .rbankPositive
                )
                InfoRow(label: "Zinssatz", value: RBankFormat.percent(account.interestRate) + " p. a.")
                InfoRow(
                    label: "Laufzeit",
                    value: "\(RBankFormat.date(account.startDate)) – \(RBankFormat.date(account.endDate))"
                )
                if let creditedAt = account.interestCreditedAt {
                    InfoRow(label: "Zinsen gutgeschrieben", value: RBankFormat.date(creditedAt))
                }
                if let payoutDate = account.payoutDate {
                    InfoRow(label: "Ausgezahlt am", value: RBankFormat.date(payoutDate))
                }
            }
        }

        SurfaceCard(padding: 20) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = FestgeldMath.remaining(endDate: account.endDate, now: context.date)
                VStack(alignment: .leading, spacing: 8) {
                    Text(remaining.expired ? "Abgelaufen" : "Restlaufzeit")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    Text(countdownText(remaining))
                        .font(.system(.title3, design: .monospaced, weight: .semibold))
                        .foregroundStyle(remaining.expired ? Color.rbankNegative : Color.rbankLabel)
                        .monospacedDigit()
                        .accessibilityLabel(remaining.expired ? "Abgelaufen" : "Noch \(remaining.days) Tage, \(remaining.hours) Stunden, \(remaining.minutes) Minuten")
                    if !remaining.expired {
                        Text("Die Zinsen werden bei Fälligkeit automatisch gutgeschrieben.")
                            .font(.footnote)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }

        if account.status == .unlocked {
            SurfaceCard(padding: 20) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Dein Festgeld ist frei")
                            .font(.headline)
                            .foregroundStyle(Color.rbankLabel)
                        Text("Die Laufzeit ist beendet und die Zinsen wurden gutgeschrieben. Verlängere das Festgeld oder zahle den Anlagebetrag auf dein Girokonto aus.")
                            .font(.subheadline)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Button {
                        Task { await perform(.renew) }
                    } label: {
                        actionLabel("Festgeld verlängern", action: .renew)
                    }
                    .rbankPrimaryButton()
                    .disabled(pendingAction != nil)

                    Button {
                        showPayoutConfirmation = true
                    } label: {
                        actionLabel("Alles ins Guthaben auszahlen", action: .payout)
                    }
                    .rbankSecondaryButton()
                    .disabled(pendingAction != nil)
                }
            }
        } else if account.status == .paidOut {
            MessageBanner(
                text: "Dieses Festgeld wurde bereits ausgezahlt.",
                tone: .neutral,
                icon: "checkmark.circle"
            )
        }
    }

    private func statusTone(_ status: FestgeldStatus) -> RBankTone {
        switch status {
        case .active: return .purple
        case .unlocked: return .accent
        case .paidOut: return .neutral
        }
    }

    private func countdownText(_ remaining: (days: Int, hours: Int, minutes: Int, seconds: Int, expired: Bool)) -> String {
        if remaining.expired { return "Laufzeit beendet" }
        return String(
            format: "%dT %02d:%02d:%02d",
            remaining.days,
            remaining.hours,
            remaining.minutes,
            remaining.seconds
        )
    }

    @ViewBuilder
    private func actionLabel(_ title: String, action: FestgeldAction) -> some View {
        if pendingAction == action {
            HStack(spacing: 10) {
                ProgressView()
                    .tint(action == .renew ? Color.rbankOnAccent : Color.rbankAccent)
                Text(action == .renew ? "Wird verlängert…" : "Wird ausgezahlt…")
            }
        } else {
            Text(title)
        }
    }

    private func perform(_ action: FestgeldAction) async {
        guard pendingAction == nil else { return }
        pendingAction = action
        message = nil
        errorMessage = nil
        defer { pendingAction = nil }

        do {
            switch action {
            case .renew:
                try await appModel.api.renewFestgeld(id: accountId)
                await model.refresh(appModel: appModel)
                message = "Festgeld wurde verlängert."
            case .payout:
                try await appModel.api.payoutFestgeld(id: accountId)
                await model.refresh(appModel: appModel)
                message = "Festgeld wurde auf dein Girokonto ausgezahlt."
            }
            await appModel.refreshProfile()
            appModel.dataDidChange()
            successFeedback += 1
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }
}
