import Foundation

struct UserProfile: Decodable, Equatable {
    var id: String
    var balanceCents: Int
    var airBalance: Int
    var customerId: String
    var displayName: String?
    var hasPin: Bool?
    var showDonationBoxesList: Bool?
    var transactions: [BankTransaction]

    enum CodingKeys: String, CodingKey {
        case id, balanceCents, airBalance, customerId, displayName
        case hasPin, showDonationBoxesList, transactions
    }

    init(
        id: String = "",
        balanceCents: Int = 0,
        airBalance: Int = 0,
        customerId: String = "",
        displayName: String? = nil,
        hasPin: Bool? = nil,
        showDonationBoxesList: Bool? = nil,
        transactions: [BankTransaction] = []
    ) {
        self.id = id
        self.balanceCents = balanceCents
        self.airBalance = airBalance
        self.customerId = customerId
        self.displayName = displayName
        self.hasPin = hasPin
        self.showDonationBoxesList = showDonationBoxesList
        self.transactions = transactions
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? ""
        balanceCents = try container.decodeIfPresent(Int.self, forKey: .balanceCents) ?? 0
        airBalance = try container.decodeIfPresent(Int.self, forKey: .airBalance) ?? 0
        customerId = try container.decodeIfPresent(String.self, forKey: .customerId) ?? ""
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName)
        hasPin = try container.decodeIfPresent(Bool.self, forKey: .hasPin)
        showDonationBoxesList = try container.decodeIfPresent(Bool.self, forKey: .showDonationBoxesList)
        transactions = try container.decodeIfPresent([BankTransaction].self, forKey: .transactions) ?? []
    }

    static let empty = UserProfile()

    var hasPaymentPin: Bool { hasPin ?? true }
    var donationsEnabled: Bool { showDonationBoxesList ?? false }
    var resolvedName: String { displayName?.nonEmpty ?? "Kunde \(customerId)" }
    var initials: String {
        let parts = resolvedName
            .split(whereSeparator: { $0 == " " || $0 == "-" })
            .prefix(2)
        let letters = parts.compactMap { $0.first }.map(String.init).joined()
        return letters.isEmpty ? "RB" : letters.uppercased()
    }
}

enum TransactionDirection: String, Decodable {
    case incoming = "INCOMING"
    case outgoing = "OUTGOING"
}

enum Currency: String, Codable, CaseIterable, Identifiable {
    case eur = "EUR"
    case air = "AIR"

    var id: String { rawValue }
    var title: String { self == .eur ? "Euro" : "AirCoin" }
    var shortTitle: String { rawValue }
}

struct BankTransaction: Decodable, Identifiable, Equatable {
    let id: String
    let type: TransactionDirection
    let amount: Int
    let currency: Currency
    let description: String
    let source: String
    let transferId: String?
    let date: Date
    let createdAt: Date

    var sourceLabel: String {
        switch source {
        case "ADMIN": return "Bank"
        case "TRANSFER": return "Überweisung"
        case "CHECKOUT": return "Checkout"
        case "DONATION": return "Spende"
        case "REFUND": return "Erstattung"
        case "OVERDRAFT_INTEREST": return "Dispozins"
        case "LOAN_DISBURSEMENT": return "Kredit"
        case "LOAN_REPAYMENT": return "Rate"
        case "CARD_TOPUP": return "Karte"
        case "PAYOUT": return "Auszahlung"
        default: return "Bank"
        }
    }

    var sourceSymbol: String {
        switch source {
        case "TRANSFER": return "arrow.left.arrow.right"
        case "CHECKOUT": return "bag"
        case "DONATION": return "heart"
        case "REFUND": return "arrow.uturn.backward"
        case "LOAN_DISBURSEMENT": return "banknote"
        case "LOAN_REPAYMENT": return "calendar.badge.clock"
        case "OVERDRAFT_INTEREST": return "percent"
        case "CARD_TOPUP": return "creditcard"
        case "PAYOUT": return "arrow.down.circle"
        default: return "building.columns"
        }
    }
}

struct CustomerSuggestion: Decodable, Identifiable, Hashable {
    let customerId: String
    let displayName: String

    var id: String { customerId }
}

struct ResolveRecipientResponse: Decodable {
    let customerId: String?
    let displayName: String?
    let error: String?
}

extension String {
    var nonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
