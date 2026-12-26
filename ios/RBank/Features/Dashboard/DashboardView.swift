import Observation
import SwiftUI

@MainActor
@Observable
final class DashboardModel {
    var festgeldAccounts: [FestgeldAccount] = []
    var loans: [Loan] = []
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
            async let profileTask = appModel.api.me()
            async let festgeldTask = appModel.api.festgeldAccounts()
            async let loansTask = appModel.api.loans()
            let (profile, accounts, loanList) = try await (profileTask, festgeldTask, loansTask)
            appModel.updateProfile(profile)
            festgeldAccounts = accounts
            loans = loanList
            hasLoaded = true
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
        isLoading = false
    }
}

struct DashboardView: View {
    @Environment(AppModel.self) private var appModel
    @State private var model = DashboardModel()

    private var user: UserProfile { appModel.user }
    private var savingsTotal: Int {
        model.festgeldAccounts
            .filter { $0.status != .paidOut }
            .reduce(0) { $0 + $1.amount }
    }
    private var loanDebt: Int {
        model.loans
            .filter { $0.status == .active }
            .reduce(0) { $0 + $1.remainingAmount }
    }
    private var netTotal: Int { user.balanceCents + savingsTotal - loanDebt }
    private var activeSavingsCount: Int {
        model.festgeldAccounts.filter { $0.status == .active }.count
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                if let errorMessage = model.errorMessage, model.isLoading == false, model.festgeldAccounts.isEmpty, model.loans.isEmpty {
                    ErrorStateView(message: errorMessage) {
                        Task { await model.refresh(appModel: appModel) }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                } else {
                    if let errorMessage = model.errorMessage {
                        MessageBanner(text: errorMessage, tone: .warning)
                    }

                    balanceHero
                        .padding(.top, 4)

                    quickActions

                    accountsSection

                    recentSection
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Übersicht")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await model.refresh(appModel: appModel)
        }
        .task(id: appModel.dataRevision) {
            await model.load(appModel: appModel, force: appModel.dataRevision > 0)
        }
    }

    // MARK: - Vermögen

    private var balanceHero: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(RBankGradients.navy)

            RBankGradients.navyGlow
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Gesamtvermögen")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.72))
                    Spacer()
                    Text(user.resolvedName)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white.opacity(0.64))
                        .lineLimit(1)
                }

                Text(Money.euro(netTotal))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .padding(.top, 8)
                    .accessibilityLabel("Gesamtvermögen \(Money.euro(netTotal))")

                Text("Girokonto \(Money.euro(user.balanceCents)) · Festgeld \(Money.euro(savingsTotal))")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.68))
                    .padding(.top, 6)

                Rectangle()
                    .fill(Color.white.opacity(0.14))
                    .frame(height: 1)
                    .padding(.vertical, 18)

                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("AirCoin")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.64))
                        Text(Money.air(user.airBalance))
                            .font(.body.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 3) {
                        Text("Kundennummer")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.64))
                        Text(user.customerId)
                            .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private var quickActions: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4),
            spacing: 14
        ) {
            Button {
                appModel.selectedTab = .pay
            } label: {
                quickActionLabel(title: "Überweisen", icon: "arrow.left.arrow.right", filled: true)
            }
            .buttonStyle(.plain)

            Button {
                appModel.selectedTab = .scan
            } label: {
                quickActionLabel(title: "QR scannen", icon: "qrcode.viewfinder")
            }
            .buttonStyle(.plain)

            Button {
                appModel.selectedTab = .activity
            } label: {
                quickActionLabel(title: "Verlauf", icon: "list.bullet.rectangle")
            }
            .buttonStyle(.plain)

            NavigationLink {
                FestgeldListView()
            } label: {
                quickActionLabel(title: "Festgeld", icon: "chart.line.uptrend.xyaxis")
            }
            .buttonStyle(.plain)
        }
    }

    private func quickActionLabel(title: String, icon: String, filled: Bool = false) -> some View {
        VStack(spacing: 8) {
            IconBadge(systemName: icon, size: 52, filled: filled)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.rbankLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 78, alignment: .top)
        .contentShape(Rectangle())
    }

    // MARK: - Konten

    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Konten")

            SurfaceCard(padding: 0) {
                VStack(spacing: 0) {
                    accountRow(
                        icon: "eurosign.circle.fill",
                        tone: .accent,
                        title: "Girokonto",
                        subtitle: "Verfügbar in Euro",
                        value: Money.euro(user.balanceCents)
                    )

                    rowDivider

                    accountRow(
                        icon: "bitcoinsign.circle.fill",
                        tone: .positive,
                        title: "AirCoin",
                        subtitle: "Kleine eigene Währung",
                        value: Money.air(user.airBalance)
                    )

                    rowDivider

                    NavigationLink {
                        FestgeldListView()
                    } label: {
                        accountRow(
                            icon: "chart.line.uptrend.xyaxis.circle.fill",
                            tone: .purple,
                            title: "Festgeld",
                            subtitle: activeSavingsCount == 1 ? "1 aktive Anlage" : "\(activeSavingsCount) aktive Anlagen",
                            value: Money.euro(savingsTotal),
                            showsChevron: true
                        )
                    }
                    .buttonStyle(.plain)

                    rowDivider

                    NavigationLink {
                        LoansView()
                    } label: {
                        accountRow(
                            icon: "calendar.badge.clock",
                            tone: .warning,
                            title: "Kredite",
                            subtitle: "Offener Betrag",
                            value: Money.euro(loanDebt),
                            showsChevron: true
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var rowDivider: some View {
        Divider()
            .padding(.leading, 68)
    }

    private func accountRow(
        icon: String,
        tone: RBankTone,
        title: String,
        subtitle: String,
        value: String,
        showsChevron: Bool = false
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3.weight(.medium))
                .foregroundStyle(tone.foreground)
                .frame(width: 40, height: 40)
                .background(Circle().fill(tone.background))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Color.rbankLabel)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            Spacer(minLength: 8)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.rbankLabel)
                .multilineTextAlignment(.trailing)
                .minimumScaleFactor(0.8)
                .lineLimit(1)

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.rbankTertiaryLabel)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    // MARK: - Aktivitäten

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(
                title: "Letzte Aktivitäten",
                actionTitle: user.transactions.isEmpty ? nil : "Alle"
            ) {
                appModel.selectedTab = .activity
            }

            if user.transactions.isEmpty {
                SurfaceCard(padding: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Noch keine Transaktionen")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        Text("Deine erste Überweisung oder Zahlung erscheint hier.")
                            .font(.subheadline)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                    }
                }
            } else {
                SurfaceCard(padding: 0) {
                    VStack(spacing: 0) {
                        ForEach(Array(user.transactions.prefix(5).enumerated()), id: \.element.id) { index, transaction in
                            TransactionRowView(transaction: transaction, showsTime: true)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                            if index < min(5, user.transactions.count) - 1 {
                                Divider().padding(.leading, 68)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct TransactionRowView: View {
    let transaction: BankTransaction
    var showsTime: Bool = false

    private var tone: RBankTone {
        switch transaction.source {
        case "DONATION": return .purple
        case "REFUND", "CHECKOUT", "LOAN_DISBURSEMENT", "PAYOUT": return .accent
        case "LOAN_REPAYMENT", "TRANSFER": return .positive
        case "OVERDRAFT_INTEREST": return .negative
        default: return .neutral
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: transaction.sourceSymbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tone.foreground)
                .frame(width: 40, height: 40)
                .background(Circle().fill(tone.background))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.description)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(2)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(Money.signed(transaction.amount, direction: transaction.type, currency: transaction.currency))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(transaction.type == .incoming ? Color.rbankPositive : Color.rbankLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        let timePart = showsTime ? "\(RBankFormat.time(transaction.date)) · " : ""
        return "\(timePart)\(transaction.sourceLabel) · \(transaction.currency.rawValue)"
    }
}
