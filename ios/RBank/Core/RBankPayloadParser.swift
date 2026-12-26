import Foundation

enum RBankPaymentTarget: Equatable {
    case recipient(userId: String)
    case checkout(token: String)
}

enum RBankPayloadParser {
    static let payPrefix = "RBANK:PAY:"
    static let checkoutPrefix = "RBANK:CHECKOUT:"

    static func personalPayload(userId: String) -> String {
        "\(payPrefix)\(userId)"
    }

    static func parse(_ rawValue: String, baseURL: URL = AppConfig.baseURL) -> RBankPaymentTarget? {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.hasPrefix(payPrefix) {
            let userId = String(trimmed.dropFirst(payPrefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            return isValidCUID(userId) ? .recipient(userId: userId) : nil
        }

        if trimmed.hasPrefix(checkoutPrefix) {
            let token = String(trimmed.dropFirst(checkoutPrefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            return isValidPaymentToken(token) ? .checkout(token: token) : nil
        }

        if isValidPaymentToken(trimmed) {
            return .checkout(token: trimmed)
        }

        let withScheme: String
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            withScheme = trimmed
        } else {
            withScheme = "https://\(trimmed)"
        }

        guard let url = URL(string: withScheme), let host = url.host?.lowercased() else {
            return nil
        }
        let baseHost = baseURL.host?.lowercased() ?? ""
        guard !baseHost.isEmpty, host == baseHost || host == "www.\(baseHost)" else {
            return nil
        }

        let segments = url.path.split(separator: "/").map(String.init)

        if segments.count == 2, segments[0] == "pay", isValidPaymentToken(segments[1]) {
            return .checkout(token: segments[1])
        }
        if segments.count == 3, segments[0] == "embed", segments[1] == "pay", isValidPaymentToken(segments[2]) {
            return .checkout(token: segments[2])
        }
        if segments.count >= 2, segments[0] == "zahlungen", isValidCUID(segments[1]) {
            return .recipient(userId: segments[1])
        }
        return nil
    }

    static func isValidCUID(_ value: String) -> Bool {
        value.range(of: #"^c[a-z0-9]{24,}$"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    static func isValidPaymentToken(_ value: String) -> Bool {
        value.range(of: #"^pay_[a-f0-9]{24,}$"#, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
