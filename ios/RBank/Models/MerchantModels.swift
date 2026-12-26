import Foundation

enum MerchantSessionStatus: String, Decodable {
    case pending = "PENDING"
    case completed = "COMPLETED"
    case cancelled = "CANCELLED"
    case expired = "EXPIRED"
    case refunded = "REFUNDED"

    var label: String {
        switch self {
        case .pending: return "Ausstehend"
        case .completed: return "Bezahlt"
        case .cancelled: return "Storniert"
        case .expired: return "Abgelaufen"
        case .refunded: return "Erstattet"
        }
    }
}

struct MerchantSession: Decodable, Identifiable, Equatable {
    let token: String
    let amount: Int
    let currency: String
    let description: String
    let status: MerchantSessionStatus
    let customerId: String?
    let customerName: String?
    let paidAt: Date?
    let createdAt: Date
    let refundedAt: Date?

    var id: String { token }
    var customerLabel: String { customerName ?? customerId ?? "—" }
    var date: Date { paidAt ?? createdAt }
}

struct Merchant: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let merchantId: String
    let isActive: Bool
    let createdAt: Date
    let sessionCount: Int
    let totalVolumeCents: Int
    let volumeTodayCents: Int
    let volumeMonthCents: Int
    let sessions: [MerchantSession]
}

struct DonationBox: Decodable, Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let slug: String
    let link: String
    let createdAt: Date
    let ownerName: String
    let ownerCustomerId: String

    var url: URL? { URL(string: link) }
}
