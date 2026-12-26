import Foundation

struct APIErrorPayload: Decodable {
    let error: String?
    let remainingAttempts: Int?
    let lockedUntil: String?
    let status: String?
}

enum APIError: LocalizedError {
    case unauthorized
    case server(status: Int, message: String, remainingAttempts: Int?, lockedUntil: String?)
    case invalidResponse
    case network(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            return "Deine Sitzung ist abgelaufen. Bitte melde dich erneut an."
        case let .server(_, message, _, _):
            return message
        case .invalidResponse:
            return "Die Antwort des Servers konnte nicht gelesen werden."
        case let .network(message):
            return message
        case .decoding:
            return "Die Daten des Servers haben ein unerwartetes Format."
        }
    }

    var userMessage: String {
        errorDescription ?? "Die Aktion konnte nicht ausgeführt werden."
    }

    var isUnauthorized: Bool {
        if case .unauthorized = self { return true }
        return false
    }

    var isNetwork: Bool {
        if case .network = self { return true }
        return false
    }

    var remainingAttempts: Int? {
        if case let .server(_, _, remainingAttempts, _) = self { return remainingAttempts }
        return nil
    }

    var statusCode: Int? {
        if case let .server(status, _, _, _) = self { return status }
        return nil
    }
}

extension Error {
    var rbankMessage: String {
        if let apiError = self as? APIError {
            return apiError.userMessage
        }
        return "Die Aktion konnte nicht ausgeführt werden. Bitte versuche es erneut."
    }

    var isRBankUnauthorized: Bool {
        (self as? APIError)?.isUnauthorized == true
    }

    var rbankRemainingAttempts: Int? {
        (self as? APIError)?.remainingAttempts
    }
}
