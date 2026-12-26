import Foundation

enum CheckoutStatus: String, Decodable {
    case pending = "PENDING"
    case completed = "COMPLETED"
    case cancelled = "CANCELLED"
    case expired = "EXPIRED"
    case refunded = "REFUNDED"

    var unavailableMessage: String {
        switch self {
        case .pending: return ""
        case .completed: return "Dieser Checkout wurde bereits bezahlt."
        case .cancelled: return "Dieser Checkout wurde abgebrochen."
        case .expired: return "Dieser Checkout ist abgelaufen."
        case .refunded: return "Dieser Checkout wurde bereits erstattet."
        }
    }
}

struct CheckoutSummary: Decodable, Equatable {
    let status: CheckoutStatus
    let amount: Int
    let currency: String
    let description: String
    let merchantName: String
    let donationBoxName: String?
    let expiresAt: Date

    var payeeName: String { donationBoxName ?? merchantName }
}

struct CheckoutConfirmResponse: Decodable {
    let success: Bool
    let transactionId: String?
    let redirectUrl: String?
}

struct PaymentResult: Decodable {
    let success: Bool
    let transferId: String
}
