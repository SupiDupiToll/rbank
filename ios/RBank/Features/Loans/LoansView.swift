import Observation
import SwiftUI

@MainActor
@Observable
final class LoansModel {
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
            loans = try await appModel.api.loans()
            hasLoaded = true
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
        isLoading = false
    }
}

// MARK: - Übersicht

struct LoansView: View {
    @Environment(AppModel.self) private var appModel
    @State private var model = LoansModel()
    @State private var showApplication = false

    private var activeLoans: [Loan] {
        model.loans.filter { $0.status == .active }
    }
    private var totalBorrowed: Int {
        activeLoans.reduce(0) { $0 + $1.amount }
    }
    private var totalRemaining: Int {
        activeLoans.reduce(0) { $0 + $1.remainingAmount }
    }
    private var nextPayment: (loan: Loan, payment: LoanPayment)? {
        activeLoans
            .compactMap { loan in
                loan.nextPayment.map { (loan: loan, payment: $0) }
            }
            .min { $0.payment.scheduledDate < $1.payment.scheduledDate }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                if model.isLoading && model.loans.isEmpty {
                    LoadingCard(rows: 3)
                } else if let errorMessage = model.errorMessage, model.loans.isEmpty {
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

                    if let nextPayment {
                        NavigationLink {
                            LoanDetailView(loanId: nextPayment.loan.id, model: model)
                        } label: {
                            nextPaymentCard(nextPayment.loan, nextPayment.payment)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        showApplication = true
                    } label: {
                        Label("Kredit beantragen", systemImage: "plus")
                    }
                    .rbankPrimaryButton()

                    if model.loans.isEmpty {
                        EmptyStateView(
                            icon: "doc.text",
                            title: "Noch keine Kredite",
                            message: "Du hast noch keinen Kredit beantragt. Wähle Betrag und Laufzeit passend zu deinem Vorhaben."
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.top, 12)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            RBankSectionTitle(title: "Meine Kredite")
                            SurfaceCard(padding: 0) {
                                VStack(spacing: 0) {
                                    ForEach(Array(model.loans.enumerated()), id: \.element.id) { index, loan in
                                        NavigationLink {
                                            LoanDetailView(loanId: loan.id, model: model)
                                        } label: {
                                            LoanRow(loan: loan)
                                        }
                                        .buttonStyle(.plain)
                                        if index < model.loans.count - 1 {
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
        .navigationTitle("Kredite")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(isPresented: $showApplication) {
            LoanApplicationView(model: model)
        }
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
                    Label("Kredite gesamt", systemImage: "doc.text")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    Spacer(minLength: 8)
                    StatusChip(text: "\(activeLoans.count) aktiv", tone: .accent)
                }

                Text(Money.euro(totalBorrowed))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                HStack(spacing: 28) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Offener Betrag")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text(Money.euro(totalRemaining))
                            .font(.body.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Aktive Kredite")
                            .font(.caption)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text("\(activeLoans.count)")
                            .font(.body.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                    }
                }
            }
        }
    }

    private func nextPaymentCard(_ loan: Loan, _ payment: LoanPayment) -> some View {
        SurfaceCard(padding: 18) {
            HStack(alignment: .center, spacing: 12) {
                IconBadge(systemName: "calendar.badge.clock", tint: .rbankAccent, size: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Nächste Rate")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    Text("\(Money.euro(payment.amount)) am \(RBankFormat.date(payment.scheduledDate))")
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.rbankLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(loan.productName) · Rate \(payment.installmentNumber)")
                        .font(.caption)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.rbankTertiaryLabel)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct LoanRow: View {
    let loan: Loan

    private var tone: RBankTone {
        switch loan.status {
        case .pending: return .warning
        case .active, .approved: return .accent
        case .completed: return .positive
        case .rejected: return .negative
        case .cancelled: return .neutral
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(loan.productName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                        .lineLimit(1)
                    StatusChip(text: loan.status.label, tone: tone)
                }
                Text("\(loan.termMonths) Monate · \(RBankFormat.compactPercent(loan.interestRate)) p. a. · \(RBankFormat.date(loan.createdAt))")
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Text(Money.euro(loan.amount))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if loan.status == .active {
                    Text("Rest \(Money.euro(loan.remainingAmount))")
                        .font(.caption.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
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

// MARK: - Kredit beantragen

private enum LoanApplicationStep: Int, CaseIterable {
    case amount
    case product
    case details
    case review

    var title: String {
        switch self {
        case .amount: return "Betrag"
        case .product: return "Angebot"
        case .details: return "Details"
        case .review: return "Prüfen"
        }
    }
}

struct LoanApplicationView: View {
    let model: LoansModel

    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss

    @State private var products: [LoanProduct] = []
    @State private var isLoadingProducts = true
    @State private var loadError: String?
    @State private var step: LoanApplicationStep = .amount
    @State private var amountText = ""
    @State private var selectedProductId = ""
    @State private var termMonths = 12
    @State private var purpose = ""
    @State private var message: String?
    @State private var isSubmitting = false
    @State private var didSubmit = false

    private var amountCents: Int? { Money.parseCents(amountText) }
    private var matchingProducts: [LoanProduct] {
        guard let cents = amountCents else { return [] }
        return products.filter { cents >= $0.minAmount && cents <= $0.maxAmount }
    }
    private var selectedProduct: LoanProduct? {
        matchingProducts.first(where: { $0.id == selectedProductId }) ?? matchingProducts.first
    }
    private var minProductAmount: Int { products.map(\.minAmount).min() ?? 0 }
    private var maxProductAmount: Int { products.map(\.maxAmount).max() ?? 0 }
    private var monthlyPayment: Int? {
        guard let product = selectedProduct, let cents = amountCents, cents > 0 else { return nil }
        return LoanMath.monthlyPayment(
            amountCents: cents,
            annualRate: product.interestRate,
            termMonths: termMonths
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if didSubmit {
                    successContent
                } else if isLoadingProducts {
                    LoadingCard(rows: 3)
                        .padding(.top, 4)
                } else if let loadError {
                    ErrorStateView(message: loadError) {
                        Task { await loadProducts() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else if products.isEmpty {
                    EmptyStateView(
                        icon: "doc.text",
                        title: "Keine Kreditangebote",
                        message: "Zurzeit sind keine Kreditprodukte verfügbar. Schau später wieder vorbei.",
                        actionTitle: "Zurück",
                        action: { dismiss() }
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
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
        .navigationTitle("Kredit beantragen")
        .navigationBarTitleDisplayMode(.inline)
        .rbankKeyboardDone()
        .task {
            if products.isEmpty, loadError == nil {
                await loadProducts()
            }
        }
    }

    private var stepIndicator: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProgressView(value: Double(step.rawValue + 1), total: Double(LoanApplicationStep.allCases.count))
                .tint(Color.rbankAccent)
            Text("Schritt \(step.rawValue + 1) von \(LoanApplicationStep.allCases.count) · \(step.title)")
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
        case .product:
            productStep
        case .details:
            detailsStep
        case .review:
            reviewStep
        }
    }

    // MARK: Betrag

    private var amountStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Wie viel brauchst du?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Gib den gewünschten Kreditbetrag ein.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Kreditbetrag")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                AmountField(title: "Kreditbetrag in Euro", currencyLabel: "€", text: $amountText)
                    .onChange(of: amountText) { _, _ in
                        message = nil
                    }
            }

            SurfaceCard {
                VStack(spacing: 12) {
                    InfoRow(
                        label: "Möglicher Betrag",
                        value: "\(Money.euro(minProductAmount)) – \(Money.euro(maxProductAmount))"
                    )
                    InfoRow(label: "Angebote", value: "\(products.count)")
                }
            }

            Button("Weiter") {
                message = nil
                guard let cents = amountCents, cents > 0 else {
                    message = "Bitte einen gültigen Betrag eingeben."
                    return
                }
                guard !matchingProducts.isEmpty else {
                    message = "Kein passendes Angebot für diesen Betrag. Wähle einen Betrag zwischen \(Money.euro(minProductAmount)) und \(Money.euro(maxProductAmount)) oder schau später wieder vorbei."
                    return
                }
                if !matchingProducts.contains(where: { $0.id == selectedProductId }) {
                    selectProduct(matchingProducts[0])
                }
                hideKeyboard()
                step = .product
            }
            .rbankPrimaryButton()
            .disabled((amountCents ?? 0) <= 0)
        }
    }

    // MARK: Angebot

    private var productStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Wähle dein Angebot")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Passend zu \(Money.euro(amountCents ?? 0))")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            if matchingProducts.isEmpty {
                MessageBanner(
                    text: "Kein passendes Angebot für diesen Betrag gefunden. Gehe zurück und ändere den Betrag.",
                    tone: .warning
                )
            } else {
                VStack(spacing: 12) {
                    ForEach(matchingProducts) { product in
                        productOption(product)
                    }
                }
            }

            VStack(spacing: 10) {
                Button("Weiter") {
                    guard selectedProduct != nil else { return }
                    message = nil
                    step = .details
                }
                .rbankPrimaryButton()
                .disabled(selectedProduct == nil)

                Button("Zurück") {
                    message = nil
                    step = .amount
                }
                .rbankSecondaryButton()
            }
            .padding(.top, 4)
        }
    }

    private func productOption(_ product: LoanProduct) -> some View {
        let isSelected = product.id == selectedProduct?.id
        return Button {
            selectProduct(product)
            message = nil
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(product.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                    Spacer(minLength: 8)
                    StatusChip(text: RBankFormat.compactPercent(product.interestRate) + " p. a.", tone: isSelected ? .accent : .neutral)
                }

                Text(product.description)
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(Money.euro(product.minAmount)) – \(Money.euro(product.maxAmount)) · \(product.minTermMonths)–\(product.maxTermMonths) Monate")
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)

                if let fee = product.oneTimeFeeCents, fee > 0 {
                    Text("Einmalgebühr \(Money.euro(fee))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.rbankSecondaryLabel)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? Color.rbankAccent.opacity(0.10) : Color.rbankSurface)
            )
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(Color.rbankAccent)
                        .padding(14)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Details

    private var detailsStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Details festlegen")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Passe Laufzeit und Verwendungszweck an.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            if let product = selectedProduct {
                SurfaceCard {
                    VStack(spacing: 14) {
                        InfoRow(label: "Angebot", value: product.name)
                        Divider()
                        InfoRow(label: "Kreditbetrag", value: Money.euro(amountCents ?? 0))
                        Divider()
                        InfoRow(label: "Zinssatz", value: RBankFormat.percent(product.interestRate) + " p. a.")
                    }
                }

                SurfaceCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Laufzeit")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        Stepper(value: $termMonths, in: product.minTermMonths...product.maxTermMonths) {
                            Text("\(termMonths) Monate")
                                .font(.body.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(Color.rbankLabel)
                        }
                        .accessibilityLabel("Laufzeit in Monaten")
                        .accessibilityValue("\(termMonths) Monate")
                        Text("Möglich sind \(product.minTermMonths) bis \(product.maxTermMonths) Monate.")
                            .font(.footnote)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Verwendungszweck (optional)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                    TextField("z. B. Auto, Umbau, Ausbildung", text: $purpose)
                        .foregroundStyle(Color.rbankLabel)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.rbankSurface)
                        )
                        .onChange(of: purpose) { _, newValue in
                            let limited = RBankValidators.limitedText(newValue, limit: 200)
                            if limited != newValue { purpose = limited }
                        }
                        .accessibilityLabel("Verwendungszweck")
                }

                if let monthlyPayment, monthlyPayment > 0 {
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Voraussichtliche Monatsrate")
                                .font(.subheadline)
                                .foregroundStyle(Color.rbankSecondaryLabel)
                            Text(Money.euro(monthlyPayment))
                                .font(.system(.title, design: .default, weight: .bold))
                                .monospacedDigit()
                                .foregroundStyle(Color.rbankLabel)
                            Text("Bei \(RBankFormat.percent(product.interestRate)) Zinsen p. a. über \(termMonths) Monate.")
                                .font(.footnote)
                                .foregroundStyle(Color.rbankSecondaryLabel)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }

            VStack(spacing: 10) {
                Button("Weiter") {
                    hideKeyboard()
                    message = nil
                    step = .review
                }
                .rbankPrimaryButton()
                .disabled(selectedProduct == nil)

                Button("Zurück") {
                    message = nil
                    step = .product
                }
                .rbankSecondaryButton()
            }
            .padding(.top, 4)
        }
        .onAppear {
            if let product = selectedProduct, !(product.minTermMonths...product.maxTermMonths).contains(termMonths) {
                termMonths = min(max(12, product.minTermMonths), product.maxTermMonths)
            }
        }
    }

    // MARK: Prüfen

    private var reviewStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Alles korrekt?")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Prüfe deine Angaben und reiche den Kreditantrag ein.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            if let product = selectedProduct {
                SurfaceCard {
                    VStack(spacing: 14) {
                        InfoRow(label: "Angebot", value: product.name)
                        Divider()
                        InfoRow(label: "Kreditbetrag", value: Money.euro(amountCents ?? 0))
                        Divider()
                        InfoRow(label: "Zinssatz", value: RBankFormat.percent(product.interestRate) + " p. a.")
                        Divider()
                        InfoRow(label: "Laufzeit", value: "\(termMonths) Monate")
                        if let monthlyPayment {
                            Divider()
                            InfoRow(label: "Monatliche Rate", value: Money.euro(monthlyPayment))
                        }
                        if let fee = product.oneTimeFeeCents, fee > 0 {
                            Divider()
                            InfoRow(label: "Einmalgebühr", value: Money.euro(fee))
                        }
                        if let purpose = purpose.nonEmpty {
                            Divider()
                            InfoRow(label: "Verwendungszweck", value: purpose)
                        }
                    }
                }
            }

            VStack(spacing: 10) {
                Button {
                    Task { await submitApplication() }
                } label: {
                    if isSubmitting {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(Color.rbankOnAccent)
                            Text("Antrag wird gesendet…")
                        }
                    } else {
                        Text("Kredit beantragen")
                    }
                }
                .rbankPrimaryButton()
                .disabled(isSubmitting)

                Button("Zurück") {
                    message = nil
                    step = .details
                }
                .rbankSecondaryButton()
                .disabled(isSubmitting)
            }
            .padding(.top, 4)
        }
    }

    // MARK: Erfolg

    private var successContent: some View {
        VStack(spacing: 20) {
            IconBadge(systemName: "checkmark.circle.fill", tint: .rbankPositive, size: 72)
            VStack(spacing: 8) {
                Text("Kreditantrag eingereicht")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Die Bank prüft deinen Antrag. Du findest ihn ab jetzt unter Kredite.")
                    .font(.body)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Zu meinen Krediten") {
                dismiss()
            }
            .rbankPrimaryButton()
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: Logik

    private func loadProducts() async {
        isLoadingProducts = true
        loadError = nil
        do {
            let loaded = try await appModel.api.loanProducts()
            products = loaded.sorted { $0.interestRate < $1.interestRate }
            if let first = products.first {
                selectProduct(first)
            }
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoadingProducts = false
    }

    private func selectProduct(_ product: LoanProduct) {
        selectedProductId = product.id
        termMonths = min(max(12, product.minTermMonths), product.maxTermMonths)
    }

    private func submitApplication() async {
        guard let product = selectedProduct, let cents = amountCents, cents > 0 else {
            message = "Bitte vervollständige deine Angaben."
            return
        }
        guard (product.minTermMonths...product.maxTermMonths).contains(termMonths) else {
            message = "Bitte wähle eine gültige Laufzeit."
            return
        }

        isSubmitting = true
        message = nil
        defer { isSubmitting = false }
        do {
            _ = try await appModel.api.applyLoan(
                productId: product.id,
                amountCents: cents,
                termMonths: termMonths,
                purpose: purpose
            )
            await model.refresh(appModel: appModel)
            await appModel.refreshProfile()
            appModel.dataDidChange()
            didSubmit = true
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            message = error.rbankMessage
        }
    }
}

// MARK: - Kredit-Detail

private enum LoanAction {
    case payInstallment
    case payoff
}

struct LoanDetailView: View {
    let loanId: String
    let model: LoansModel

    @Environment(AppModel.self) private var appModel
    @State private var loan: Loan?
    @State private var extensions: [LoanExtension] = []
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var message: String?
    @State private var errorMessage: String?
    @State private var pendingAction: LoanAction?
    @State private var showPayoffConfirmation = false
    @State private var showExtensionForm = false
    @State private var extensionTerm = 12
    @State private var extensionReason = ""
    @State private var extensionError: String?
    @State private var extensionMessage: String?
    @State private var isSubmittingExtension = false

    private var pendingExtension: LoanExtension? {
        extensions.first(where: { $0.status == .pending })
    }
    private var latestResolvedExtension: LoanExtension? {
        extensions.first(where: { $0.status != .pending })
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                if isLoading && loan == nil {
                    LoadingCard(rows: 4)
                } else if let loadError, loan == nil {
                    ErrorStateView(message: loadError) {
                        Task { await load() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else if let loan {
                    detailContent(loan)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Kredit-Detail")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable {
            await load()
        }
        .task {
            if loan == nil { await load() }
        }
        .rbankKeyboardDone()
        .confirmationDialog(
            "Kredit vorzeitig tilgen?",
            isPresented: $showPayoffConfirmation,
            titleVisibility: .visible
        ) {
            Button("Vorzeitig tilgen", role: .destructive) {
                Task { await perform(.payoff) }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Es werden der Restbetrag plus anteilige Zinsen und gegebenenfalls eine offene Einmalgebühr von deinem Girokonto abgebucht.")
        }
    }

    @ViewBuilder
    private func detailContent(_ loan: Loan) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loan.productName)
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.rbankLabel)
            HStack(spacing: 8) {
                StatusChip(text: loan.status.label, tone: statusTone(loan.status))
                Text("Beantragt am \(RBankFormat.date(loan.createdAt))")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }
            if let purpose = loan.purpose {
                Text(purpose)
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .padding(.top, 2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        if let errorMessage {
            MessageBanner(text: errorMessage, tone: .negative)
        }
        if let message {
            MessageBanner(text: message, tone: .positive)
        }
        if let loadError {
            MessageBanner(text: loadError, tone: .warning)
        }

        summaryCard(loan)

        statusContent(loan)

        if let payments = loan.payments, !payments.isEmpty {
            scheduleSection(payments)
        }
    }

    private func summaryCard(_ loan: Loan) -> some View {
        SurfaceCard(padding: 20) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Kreditbetrag")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                Text(Money.euro(loan.amount))
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let fee = loan.oneTimeFeeCents, fee > 0 {
                    Text("+ \(Money.euro(fee)) Einmalgebühr\(loan.oneTimeFeePaid ? " (bezahlt)" : "")")
                        .font(.footnote)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                }

                Divider()

                InfoRow(label: "Monatsrate", value: Money.euro(loan.monthlyPayment))
                InfoRow(label: "Restbuchstand", value: Money.euro(loan.remainingAmount))
                InfoRow(
                    label: "Zinssatz",
                    value: loan.interestRate == 0 ? "Zinsfrei" : RBankFormat.percent(loan.interestRate) + " p. a."
                )
                InfoRow(label: "Laufzeit", value: "\(loan.termMonths) Monate · \(loan.paidCount) bezahlt")
                InfoRow(
                    label: "Bereits gezahlt",
                    value: Money.euro(loan.paidPrincipal + loan.paidInterest)
                )
                if loan.paidInterest > 0 {
                    InfoRow(label: "Davon Zinsen", value: Money.euro(loan.paidInterest))
                }
            }
        }
    }

    @ViewBuilder
    private func statusContent(_ loan: Loan) -> some View {
        switch loan.status {
        case .active:
            VStack(alignment: .leading, spacing: 16) {
                activeActions(loan)
                extensionSection(loan)
            }
        case .pending:
            MessageBanner(
                text: "Dein Kreditantrag wird von der Bank geprüft. Sobald er genehmigt ist, erscheint die Auszahlung auf deinem Girokonto.",
                tone: .accent,
                icon: "clock"
            )
        case .rejected:
            MessageBanner(
                text: "Dein Kreditantrag wurde abgelehnt.",
                tone: .negative
            )
        case .completed:
            MessageBanner(
                text: loan.paidOffAt.map { "Dieser Kredit wurde am \(RBankFormat.date($0)) vollständig abbezahlt." } ?? "Dieser Kredit ist vollständig abbezahlt.",
                tone: .positive
            )
        case .cancelled:
            MessageBanner(text: "Dieser Kredit wurde storniert.", tone: .neutral)
        case .approved:
            MessageBanner(text: "Dein Kredit wurde genehmigt und wird ausgezahlt.", tone: .accent)
        }
    }

    private func activeActions(_ loan: Loan) -> some View {
        SurfaceCard(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Kredit verwalten")
                    .font(.headline)
                    .foregroundStyle(Color.rbankLabel)

                if loan.remainingAmount > 0 {
                    Button {
                        Task { await perform(.payInstallment) }
                    } label: {
                        if pendingAction == .payInstallment {
                            HStack(spacing: 10) {
                                ProgressView()
                                    .tint(Color.rbankOnAccent)
                                Text("Rate wird bezahlt…")
                            }
                        } else {
                            Text("Rate zahlen")
                        }
                    }
                    .rbankPrimaryButton()
                    .disabled(pendingAction != nil)
                }

                if loan.remainingAmount > 0 {
                    Button {
                        showPayoffConfirmation = true
                    } label: {
                        if pendingAction == .payoff {
                            HStack(spacing: 10) {
                                ProgressView()
                                    .tint(Color.rbankAccent)
                                Text("Wird getilgt…")
                            }
                        } else {
                            Text("Vorzeitig tilgen (Restbetrag \(Money.euro(loan.remainingAmount)))")
                        }
                    }
                    .rbankSecondaryButton()
                    .disabled(pendingAction != nil)
                }
            }
        }
    }

    // MARK: Verlängerung

    @ViewBuilder
    private func extensionSection(_ loan: Loan) -> some View {
        if let pendingExtension {
            SurfaceCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Verlängerungsantrag")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        Spacer()
                        StatusChip(text: "Wird geprüft", tone: .warning)
                    }
                    Text("Gewünschte Laufzeit: \(pendingExtension.requestedTermMonths) Monate. Die Bank prüft deinen Antrag.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    if let reason = pendingExtension.reason {
                        Text("Grund: \(reason)")
                            .font(.footnote)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                    }
                }
            }
        } else {
            if let extensionMessage {
                MessageBanner(text: extensionMessage, tone: .positive)
            }
            if let extensionError {
                MessageBanner(text: extensionError, tone: .negative)
            }

            if let resolved = latestResolvedExtension {
                if resolved.status == .approved {
                    MessageBanner(
                        text: "Die Laufzeit wurde zuletzt auf \(resolved.newTermMonths ?? resolved.requestedTermMonths) Monate verlängert.",
                        tone: .accent,
                        icon: "checkmark.circle"
                    )
                } else if resolved.status == .rejected {
                    MessageBanner(
                        text: "Der letzte Verlängerungsantrag wurde abgelehnt." + (resolved.rejectionReason.map { " Grund: \($0)" } ?? ""),
                        tone: .warning
                    )
                }
            }

            if showExtensionForm {
                extensionForm(loan)
            } else {
                Button {
                    let minimumTerm = max(loan.paidCount + 1, loan.termMonths)
                    extensionTerm = min(max(minimumTerm, loan.paidCount + 1), 600)
                    extensionReason = ""
                    extensionError = nil
                    extensionMessage = nil
                    showExtensionForm = true
                } label: {
                    Label("Laufzeit verlängern", systemImage: "calendar.badge.plus")
                }
                .rbankSecondaryButton()
            }
        }
    }

    private func extensionForm(_ loan: Loan) -> some View {
        let minTerm = loan.paidCount + 1
        let maxTerm = max(minTerm, 600)
        let preview = LoanMath.monthlyPayment(
            amountCents: loan.remainingAmount,
            annualRate: loan.interestRate,
            termMonths: extensionTerm
        )

        return SurfaceCard(padding: 18) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Laufzeit verlängern")
                        .font(.headline)
                        .foregroundStyle(Color.rbankLabel)
                    Text("Strecke den Restbetrag über mehr Monate, um die monatliche Rate zu senken.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Stepper(value: $extensionTerm, in: minTerm...maxTerm) {
                    Text("Neue Laufzeit: \(extensionTerm) Monate")
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color.rbankLabel)
                }
                .accessibilityLabel("Neue Laufzeit in Monaten")
                .accessibilityValue("\(extensionTerm) Monate")
                Text("Mindestens \(minTerm) Monate, weil bereits \(loan.paidCount) Raten bezahlt sind.")
                    .font(.footnote)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)

                TextField("Grund (optional), z. B. finanzieller Engpass", text: $extensionReason)
                    .foregroundStyle(Color.rbankLabel)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.rbankFill)
                    )
                    .onChange(of: extensionReason) { _, newValue in
                        let limited = RBankValidators.limitedText(newValue, limit: 200)
                        if limited != newValue { extensionReason = limited }
                    }
                    .accessibilityLabel("Grund für die Verlängerung")

                if preview > 0 {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Voraussichtliche neue Monatsrate: \(Money.euro(preview))")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Color.rbankLabel)
                        Text("Die Bank kann Zinssatz und Einmalgebühr bei der Freigabe anpassen.")
                            .font(.footnote)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.rbankAccent.opacity(0.08))
                    )
                }

                Button {
                    Task { await submitExtension() }
                } label: {
                    if isSubmittingExtension {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(Color.rbankOnAccent)
                            Text("Antrag wird gesendet…")
                        }
                    } else {
                        Text("Antrag senden")
                    }
                }
                .rbankPrimaryButton()
                .disabled(isSubmittingExtension)

                Button("Abbrechen") {
                    hideKeyboard()
                    extensionError = nil
                    showExtensionForm = false
                }
                .rbankSecondaryButton()
                .disabled(isSubmittingExtension)
            }
        }
    }

    private func scheduleSection(_ payments: [LoanPayment]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Tilgungsplan")
            SurfaceCard(padding: 0) {
                VStack(spacing: 0) {
                    ForEach(Array(payments.enumerated()), id: \.element.id) { index, payment in
                        LoanPaymentRow(payment: payment)
                        if index < payments.count - 1 {
                            Divider().padding(.leading, 16)
                        }
                    }
                }
            }
        }
    }

    private func statusTone(_ status: LoanStatus) -> RBankTone {
        switch status {
        case .pending: return .warning
        case .active, .approved: return .accent
        case .completed: return .positive
        case .rejected: return .negative
        case .cancelled: return .neutral
        }
    }

    // MARK: Laden und Aktionen

    private func load() async {
        isLoading = true
        loadError = nil
        do {
            let loadedLoan = try await appModel.api.loan(id: loanId)
            loan = loadedLoan
            extensions = (try? await appModel.api.loanExtensions(loanId: loanId)) ?? []
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoading = false
    }

    private func perform(_ action: LoanAction) async {
        guard pendingAction == nil else { return }
        pendingAction = action
        message = nil
        errorMessage = nil
        defer { pendingAction = nil }

        do {
            switch action {
            case .payInstallment:
                try await appModel.api.payLoan(id: loanId)
                message = "Die Rate wurde bezahlt."
            case .payoff:
                try await appModel.api.payoffLoan(id: loanId)
                message = "Der Kredit wurde vollständig getilgt."
            }
            await load()
            await model.refresh(appModel: appModel)
            await appModel.refreshProfile()
            appModel.dataDidChange()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }

    private func submitExtension() async {
        guard let loan else { return }
        let minTerm = loan.paidCount + 1
        guard extensionTerm >= minTerm, extensionTerm <= 600 else {
            extensionError = "Die Laufzeit muss größer als die bereits bezahlten Raten sein."
            return
        }

        isSubmittingExtension = true
        extensionError = nil
        extensionMessage = nil
        defer { isSubmittingExtension = false }

        do {
            _ = try await appModel.api.requestLoanExtension(
                loanId: loanId,
                termMonths: extensionTerm,
                reason: extensionReason
            )
            hideKeyboard()
            showExtensionForm = false
            extensions = (try? await appModel.api.loanExtensions(loanId: loanId)) ?? extensions
            extensionMessage = "Antrag gesendet. Die Bank prüft deinen Verlängerungswunsch."
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            extensionError = error.rbankMessage
        }
    }
}

private struct LoanPaymentRow: View {
    let payment: LoanPayment

    private var tone: RBankTone {
        switch payment.status {
        case .paid: return .positive
        case .late: return .negative
        case .scheduled: return payment.scheduledDate <= Date() ? .warning : .neutral
        case .skipped: return .neutral
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(payment.installmentNumber)")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color.rbankSecondaryLabel)
                .frame(width: 30, height: 30)
                .background(Circle().fill(Color.rbankFill))
                .accessibilityLabel("Rate \(payment.installmentNumber)")

            VStack(alignment: .leading, spacing: 4) {
                Text(RBankFormat.date(payment.scheduledDate))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Zins \(Money.euro(payment.interestPortion)) · Tilgung \(Money.euro(payment.principalPortion))")
                    .font(.caption)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Rest \(Money.euro(payment.remainingBalance))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 6) {
                Text(Money.euro(payment.amount))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.rbankLabel)
                StatusChip(text: payment.status.label(scheduledDate: payment.scheduledDate), tone: tone)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
