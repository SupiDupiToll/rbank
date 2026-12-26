import Foundation

enum FestgeldStatus: String, Decodable {
    case active = "ACTIVE"
    case unlocked = "UNLOCKED"
    case paidOut = "PAID_OUT"

    var label: String {
        switch self {
        case .active: return "Aktiv"
        case .unlocked: return "Frei"
        case .paidOut: return "Ausgezahlt"
        }
    }
}

struct FestgeldAccount: Decodable, Identifiable, Equatable {
    let id: String
    let label: String
    let amount: Int
    let interestRate: Double
    let startDate: Date
    let endDate: Date
    let createdAt: Date
    let status: FestgeldStatus
    let interestCreditedAt: Date?
    let payoutDate: Date?

    var interestCents: Int {
        FestgeldMath.interestCents(
            amountCents: amount,
            annualRate: interestRate,
            startDate: startDate,
            endDate: endDate
        )
    }
}

enum FestgeldMath {
    static func durationDays(from startDate: Date, to endDate: Date) -> Int {
        let days = Int(((endDate.timeIntervalSince(startDate)) / 86_400).rounded())
        return max(1, days)
    }

    static func interestCents(
        amountCents: Int,
        annualRate: Double,
        startDate: Date,
        endDate: Date
    ) -> Int {
        let days = durationDays(from: startDate, to: endDate)
        let value = Double(amountCents) * (annualRate / 100) * (Double(days) / 365)
        return max(0, Int(value.rounded()))
    }

    static func remaining(endDate: Date, now: Date = Date()) -> (
        days: Int, hours: Int, minutes: Int, seconds: Int, expired: Bool
    ) {
        let total = max(0, Int(endDate.timeIntervalSince(now)))
        return (
            total / 86_400,
            (total % 86_400) / 3_600,
            (total % 3_600) / 60,
            total % 60,
            endDate <= now
        )
    }
}

enum LoanStatus: String, Decodable {
    case pending = "PENDING"
    case approved = "APPROVED"
    case active = "ACTIVE"
    case completed = "COMPLETED"
    case rejected = "REJECTED"
    case cancelled = "CANCELLED"

    var label: String {
        switch self {
        case .pending: return "Beantragt"
        case .approved: return "Genehmigt"
        case .active: return "Aktiv"
        case .completed: return "Abbezahlt"
        case .rejected: return "Abgelehnt"
        case .cancelled: return "Storniert"
        }
    }
}

struct LoanProductRef: Decodable, Equatable {
    let name: String
}

struct LoanProduct: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let description: String
    let minAmount: Int
    let maxAmount: Int
    let minTermMonths: Int
    let maxTermMonths: Int
    let interestRate: Double
    let oneTimeFeeCents: Int?
    let isActive: Bool
    let createdAt: Date
}

enum LoanPaymentStatus: String, Decodable {
    case scheduled = "SCHEDULED"
    case paid = "PAID"
    case skipped = "SKIPPED"
    case late = "LATE"

    func label(scheduledDate: Date, now: Date = Date()) -> String {
        switch self {
        case .paid: return "Bezahlt"
        case .late: return "Überfällig"
        case .scheduled: return scheduledDate <= now ? "Fällig" : "Offen"
        case .skipped: return "Übersprungen"
        }
    }
}

struct LoanPayment: Decodable, Identifiable, Equatable {
    let id: String
    let installmentNumber: Int
    let scheduledDate: Date
    let paidAt: Date?
    let amount: Int
    let principalPortion: Int
    let interestPortion: Int
    let remainingBalance: Int
    let status: LoanPaymentStatus
    let transactionId: String?
}

struct Loan: Decodable, Identifiable, Equatable {
    let id: String
    let loanProductId: String?
    let amount: Int
    let interestRate: Double
    let termMonths: Int
    let monthlyPayment: Int
    let totalInterest: Int
    let totalRepayment: Int
    let remainingAmount: Int
    let oneTimeFeeCents: Int?
    let oneTimeFeePaid: Bool
    let status: LoanStatus
    let purpose: String?
    let approvedAt: Date?
    let paidOffAt: Date?
    let createdAt: Date
    let loanProduct: LoanProductRef?
    let payments: [LoanPayment]?
    let nextPayment: LoanPayment?

    var productName: String { loanProduct?.name ?? "Kredit" }

    var paidCount: Int {
        payments?.filter { $0.status == .paid }.count ?? 0
    }

    var paidPrincipal: Int {
        payments?.filter { $0.status == .paid }.reduce(0) { $0 + $1.principalPortion } ?? 0
    }

    var paidInterest: Int {
        payments?.filter { $0.status == .paid }.reduce(0) { $0 + $1.interestPortion } ?? 0
    }
}

enum LoanExtensionStatus: String, Decodable {
    case pending = "PENDING"
    case approved = "APPROVED"
    case rejected = "REJECTED"
    case cancelled = "CANCELLED"

    var label: String {
        switch self {
        case .pending: return "Ausstehend"
        case .approved: return "Genehmigt"
        case .rejected: return "Abgelehnt"
        case .cancelled: return "Storniert"
        }
    }
}

struct LoanExtension: Decodable, Identifiable, Equatable {
    let id: String
    let loanId: String
    let requestedTermMonths: Int
    let reason: String?
    let status: LoanExtensionStatus
    let rejectionReason: String?
    let oldTermMonths: Int
    let newTermMonths: Int?
    let newInterestRate: Double?
    let newOneTimeFeeCents: Int?
    let reviewedAt: Date?
    let createdAt: Date
}

enum LoanMath {
    static func monthlyPayment(amountCents: Int, annualRate: Double, termMonths: Int) -> Int {
        guard amountCents > 0, termMonths > 0 else { return 0 }
        let monthlyRate = annualRate / 100 / 12
        if monthlyRate == 0 {
            return Int((Double(amountCents) / Double(termMonths)).rounded())
        }
        let factor = pow(1 + monthlyRate, Double(termMonths))
        let value = Double(amountCents) * (monthlyRate * factor) / (factor - 1)
        return Int(value.rounded())
    }
}

enum CardStatus: String, Decodable {
    case pending = "PENDING"
    case active = "ACTIVE"

    var label: String { self == .active ? "Aktiv" : "Noch nicht aktiviert" }
}

struct BankCard: Decodable, Equatable {
    let id: String?
    let status: CardStatus
    let email: String?
    let phoneNumber: String?
    let cardLastFour: String?
    let balanceCents: Int
    let activatedAt: Date?
    let createdAt: Date?
}
