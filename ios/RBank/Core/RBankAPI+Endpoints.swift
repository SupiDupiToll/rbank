import Foundation

extension RBankAPI {
    // MARK: - Konto

    func me() async throws -> UserProfile {
        try await send("/api/customer/me")
    }

    /// Tauscht den Einmalcode aus der Browser-Anmeldung gegen die Sitzungscookies.
    func exchangeIosLogin(code: String) async throws {
        let response: IosAuthExchangeResponse = try await send(
            "/api/ios/auth/exchange",
            method: "POST",
            body: ["code": code]
        )
        if let items = response.cookies, !items.isEmpty {
            await cookies.adoptCookies(items)
        }
    }

    func setupPin(pin: String, confirmationPin: String) async throws {
        try await sendVoid(
            "/api/customer/pin/setup",
            body: ["pin": pin, "confirmationPin": confirmationPin]
        )
    }

    func updateDonationBoxesList(enabled: Bool) async throws -> Bool {
        let response: ToggleResponse = try await send(
            "/api/customer/settings/donation-boxes-list",
            method: "POST",
            body: ["enabled": enabled]
        )
        return response.enabled
    }

    func searchCustomers(query: String) async throws -> [CustomerSuggestion] {
        let response: SearchCustomersResponse = try await send(
            "/api/customer/search?q=\(query.rbankURLComponent)"
        )
        return response.customers
    }

    func resolveRecipient(_ identifier: String) async throws -> CustomerSuggestion {
        let response: ResolveRecipientResponse = try await send(
            "/api/customer/resolve/\(identifier.rbankURLComponent)"
        )
        guard let customerId = response.customerId, let displayName = response.displayName else {
            throw APIError.server(
                status: 404,
                message: response.error ?? "Empfänger wurde nicht gefunden.",
                remainingAttempts: nil,
                lockedUntil: nil
            )
        }
        return CustomerSuggestion(customerId: customerId, displayName: displayName)
    }

    // MARK: - Überweisungen und Zahlungen

    func transfer(
        recipientCustomerId: String,
        amountCents: Int,
        currency: Currency,
        description: String?,
        pin: String
    ) async throws {
        var body: [String: Any] = [
            "recipientCustomerId": recipientCustomerId,
            "amount": amountCents,
            "currency": currency.rawValue,
            "pin": pin
        ]
        if let description = description?.nonEmpty {
            body["description"] = String(description.prefix(120))
        }
        try await sendVoid("/api/customer/transfer", body: body)
    }

    func payRecipient(recipientUserId: String, amountCents: Int, pin: String) async throws -> PaymentResult {
        try await send(
            "/api/payments",
            method: "POST",
            body: [
                "recipientUserId": recipientUserId,
                "amount": amountCents,
                "pin": pin
            ]
        )
    }

    func checkoutSummary(token: String) async throws -> CheckoutSummary {
        try await send("/api/customer/checkout/\(token.rbankURLComponent)")
    }

    func checkoutRecipient(userId: String) async throws -> CustomerSuggestion {
        try await send("/api/customer/recipient/\(userId.rbankURLComponent)")
    }

    func confirmCheckout(token: String, pin: String) async throws -> CheckoutConfirmResponse {
        try await send(
            "/api/pay/checkout/\(token.rbankURLComponent)/confirm",
            method: "POST",
            body: ["pin": pin],
            headers: ["x-rbank-native-checkout": "1"]
        )
    }

    // MARK: - Festgeld

    func festgeldAccounts() async throws -> [FestgeldAccount] {
        let response: FestgeldResponse = try await send("/api/customer/festgeld")
        return response.accounts
    }

    func renewFestgeld(id: String) async throws {
        try await sendVoid("/api/customer/festgeld/\(id.rbankURLComponent)/renew")
    }

    func payoutFestgeld(id: String) async throws {
        try await sendVoid("/api/customer/festgeld/\(id.rbankURLComponent)/payout")
    }

    // MARK: - Kredite

    func loans() async throws -> [Loan] {
        let response: LoansResponse = try await send("/api/customer/loans")
        return response.loans
    }

    func loan(id: String) async throws -> Loan {
        let response: LoanResponse = try await send("/api/customer/loans/\(id.rbankURLComponent)")
        guard let loan = response.loan else {
            throw APIError.invalidResponse
        }
        return loan
    }

    func loanProducts() async throws -> [LoanProduct] {
        let response: LoanProductsResponse = try await send("/api/customer/loans/products")
        return response.products
    }

    func applyLoan(
        productId: String,
        amountCents: Int,
        termMonths: Int,
        purpose: String?
    ) async throws -> Loan {
        var body: [String: Any] = [
            "productId": productId,
            "amount": amountCents,
            "termMonths": termMonths
        ]
        if let purpose = purpose?.nonEmpty {
            body["purpose"] = String(purpose.prefix(200))
        }
        let response: LoanResponse = try await send("/api/customer/loans/apply", method: "POST", body: body)
        guard let loan = response.loan else {
            throw APIError.invalidResponse
        }
        return loan
    }

    func payLoan(id: String) async throws {
        try await sendVoid("/api/customer/loans/\(id.rbankURLComponent)/pay")
    }

    func payoffLoan(id: String) async throws {
        try await sendVoid("/api/customer/loans/\(id.rbankURLComponent)/payoff")
    }

    func loanExtensions(loanId: String) async throws -> [LoanExtension] {
        let response: LoanExtensionsResponse = try await send(
            "/api/customer/loans/\(loanId.rbankURLComponent)/extend"
        )
        return response.extensions
    }

    func requestLoanExtension(loanId: String, termMonths: Int, reason: String?) async throws -> LoanExtension {
        var body: [String: Any] = ["termMonths": termMonths]
        if let reason = reason?.nonEmpty {
            body["reason"] = String(reason.prefix(200))
        }
        let response: LoanExtensionResponse = try await send(
            "/api/customer/loans/\(loanId.rbankURLComponent)/extend",
            method: "POST",
            body: body
        )
        return response.extensionItem
    }

    // MARK: - Karte

    func card() async throws -> BankCard? {
        let response: CardResponse = try await send("/api/cards")
        return response.card
    }

    func topUpCard(amountCents: Int, pin: String) async throws -> BankCard {
        let response: CardTopUpResponse = try await send(
            "/api/cards/topup",
            method: "POST",
            body: ["amount": amountCents, "pin": pin]
        )
        return response.card
    }

    // MARK: - Händler

    func merchants() async throws -> [Merchant] {
        let response: MerchantsResponse = try await send("/api/customer/merchants")
        return response.merchants
    }

    func refundMerchantPayment(token: String) async throws {
        try await sendVoid("/api/customer/merchants/refund/\(token.rbankURLComponent)")
    }

    // MARK: - Spendenboxen

    func donationBoxes() async throws -> [DonationBox] {
        let response: DonationBoxesResponse = try await send("/api/customer/donation-boxes")
        return response.boxes
    }

    func createDonationBox(name: String) async throws -> DonationBox {
        let response: DonationBoxResponse = try await send(
            "/api/customer/donation-boxes",
            method: "POST",
            body: ["name": name]
        )
        guard let box = response.donationBox else { throw APIError.invalidResponse }
        return box
    }

    func renameDonationBox(id: String, name: String) async throws -> DonationBox {
        let response: DonationBoxResponse = try await send(
            "/api/customer/donation-boxes/\(id.rbankURLComponent)",
            method: "PATCH",
            body: ["name": name]
        )
        guard let box = response.donationBox else { throw APIError.invalidResponse }
        return box
    }

    func deleteDonationBox(id: String) async throws {
        try await sendVoid(
            "/api/customer/donation-boxes/\(id.rbankURLComponent)",
            method: "DELETE"
        )
    }

    /// Startet eine Spende für eine Spendenbox. Der anschließend mit PIN
    /// bestätigte Checkout läuft vollständig in der App.
    func startDonationBoxCheckout(slug: String, amountCents: Int, description: String?) async throws -> String {
        var body: [String: Any] = ["amount": amountCents]
        if let description = description?.nonEmpty {
            body["description"] = String(description.prefix(120))
        }
        let response: DonationBoxCheckoutResponse = try await send(
            "/api/donation-boxes/\(slug.rbankURLComponent)/checkout",
            method: "POST",
            body: body
        )
        return response.token
    }
}

// MARK: - Interne Antworttypen

private struct IosAuthExchangeResponse: Decodable {
    let success: Bool?
    let cookies: [HandoffCookie]?
}

private struct DonationBoxCheckoutResponse: Decodable {
    let token: String
}

private struct ToggleResponse: Decodable {
    let enabled: Bool
}

private struct SearchCustomersResponse: Decodable {
    let customers: [CustomerSuggestion]
}

private struct FestgeldResponse: Decodable {
    let accounts: [FestgeldAccount]
}

private struct LoansResponse: Decodable {
    let loans: [Loan]
}

private struct LoanResponse: Decodable {
    let loan: Loan?
}

private struct LoanProductsResponse: Decodable {
    let products: [LoanProduct]
}

private struct LoanExtensionsResponse: Decodable {
    let extensions: [LoanExtension]
}

private struct LoanExtensionResponse: Decodable {
    let extensionItem: LoanExtension

    enum CodingKeys: String, CodingKey {
        case extensionItem = "extension"
    }
}

private struct CardResponse: Decodable {
    let card: BankCard?
}

private struct CardTopUpResponse: Decodable {
    let card: BankCard
}

private struct MerchantsResponse: Decodable {
    let merchants: [Merchant]
}

private struct DonationBoxesResponse: Decodable {
    let boxes: [DonationBox]
}

private struct DonationBoxResponse: Decodable {
    let donationBox: DonationBox?
}
