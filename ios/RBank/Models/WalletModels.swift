import Foundation

enum WalletPassStatus: String, Decodable {
    case active = "ACTIVE"
    case locked = "LOCKED"
    case revoked = "REVOKED"
    case none = "NONE"

    var label: String {
        switch self {
        case .active: return "Aktiv"
        case .locked: return "Gesperrt"
        case .revoked: return "Widerrufen"
        case .none: return "Nicht hinzugefügt"
        }
    }
}

struct WalletPassInfo: Decodable, Equatable {
    let serialNumber: String
    let passTypeIdentifier: String
    let cardLastFour: String
    let status: WalletPassStatus
    let createdAt: Date
    let updatedAt: Date
    let revokedAt: Date?
    let lastPushUpdate: Date?
}

struct WalletStatusResponse: Decodable, Equatable {
    let status: WalletPassStatus
    let exists: Bool
    let pass: WalletPassInfo?
}

struct WalletUpdateResponse: Decodable, Equatable {
    let success: Bool
    let pushedDevices: Int
    let updatedAt: Date
}

struct WalletPassCreation {
    let data: Data
    let unsigned: Bool
}
