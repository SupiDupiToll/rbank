import Foundation
import Security
import WebKit

struct StoredCookie: Codable, Equatable {
    var name: String
    var value: String
    var domain: String
    var path: String
    var expiresAt: Date?
}

struct HandoffCookie: Decodable {
    let name: String
    let value: String
}

/// Hält die rbank-Sitzungscookies, die nach der Anmeldung im WKWebView entstehen.
/// Die Cookies werden zusätzlich zu den WK-Cookies gespeichert, weil URLSession
/// die WKWebsiteDataStore-Cookies nicht automatisch verwendet.
@MainActor
final class CookieStore {
    private let host: String
    private let keychainService = "de.sdtoll.rbank.session-cookies"
    private let keychainAccount = "cookies-v1"
    private var cookies: [StoredCookie] = []

    init(baseURL: URL) {
        self.host = (baseURL.host ?? "").lowercased()
        loadPersisted()
    }

    func loadFromWebKit() async {
        let store = WKWebsiteDataStore.default().httpCookieStore
        let allCookies: [HTTPCookie] = await withCheckedContinuation { continuation in
            store.getAllCookies { cookies in
                continuation.resume(returning: cookies)
            }
        }

        for cookie in allCookies {
            guard matchesHost(cookie.domain) else { continue }
            upsert(
                StoredCookie(
                    name: cookie.name,
                    value: cookie.value,
                    domain: cookie.domain.lowercased(),
                    path: cookie.path.isEmpty ? "/" : cookie.path,
                    expiresAt: cookie.expiresDate
                )
            )
        }
        persist()
    }

    /// Übernimmt die Cookies aus der Browser-Anmeldung direkt aus der
    /// Austausch-Antwort. Das ist unabhängig davon, wie URLSession mehrere
    /// `Set-Cookie`-Header zusammenfasst.
    func adoptCookies(_ items: [HandoffCookie]) {
        guard !items.isEmpty else { return }
        for item in items {
            let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }
            upsert(
                StoredCookie(
                    name: name,
                    value: item.value,
                    domain: host,
                    path: "/",
                    expiresAt: nil
                )
            )
        }
        persist()
    }

    func cookieHeader(for url: URL) -> String? {
        pruneExpired()
        let targetHost = (url.host ?? "").lowercased()
        let targetPath = url.path.isEmpty ? "/" : url.path
        let applicable = cookies
            .filter { cookie in
                domain(cookie.domain, matches: targetHost) && path(targetPath, hasPrefix: cookie.path)
            }
            .sorted { $0.path.count > $1.path.count }

        guard !applicable.isEmpty else { return nil }
        return applicable.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
    }

    func value(for name: String) -> String? {
        pruneExpired()
        return cookies.first(where: { $0.name == name && matchesHost($0.domain) })?.value
    }

    func merge(response: URLResponse?) {
        guard let httpResponse = response as? HTTPURLResponse, let url = httpResponse.url else { return }

        // URLSession fasst mehrere `Set-Cookie`-Header zu einem kommagetrennten
        // Wert zusammen. Deshalb jeden Cookie einzeln parsen; sonst gehen
        // Sitzungscookies verloren.
        var received: [HTTPCookie] = []
        for (rawKey, rawValue) in httpResponse.allHeaderFields {
            guard
                let key = rawKey as? String,
                key.caseInsensitiveCompare("Set-Cookie") == .orderedSame,
                let value = rawValue as? String
            else { continue }
            for header in Self.splitSetCookieHeader(value) {
                received.append(
                    contentsOf: HTTPCookie.cookies(
                        withResponseHeaderFields: ["Set-Cookie": header],
                        for: url
                    )
                )
            }
        }
        guard !received.isEmpty else { return }

        for cookie in received {
            guard matchesHost(cookie.domain) || matchesHost(url.host ?? "") else { continue }
            upsert(
                StoredCookie(
                    name: cookie.name,
                    value: cookie.value,
                    domain: cookie.domain.lowercased(),
                    path: cookie.path.isEmpty ? "/" : cookie.path,
                    expiresAt: cookie.expiresDate
                )
            )
        }
        persist()
    }

    func clear() async {
        cookies.removeAll()
        persist()

        let store = WKWebsiteDataStore.default().httpCookieStore
        let allCookies: [HTTPCookie] = await withCheckedContinuation { continuation in
            store.getAllCookies { cookies in
                continuation.resume(returning: cookies)
            }
        }
        for cookie in allCookies where matchesHost(cookie.domain) {
            await withCheckedContinuation { continuation in
                store.delete(cookie) {
                    continuation.resume()
                }
            }
        }
    }

    /// Trennt einen zusammengefassten `Set-Cookie`-Wert an Kommas, die einen
    /// neuen Cookie-Namen einleiten. Kommas in `Expires`-Daten oder Werten
    /// bleiben erhalten.
    private static func splitSetCookieHeader(_ value: String) -> [String] {
        let characters = Array(value)
        guard !characters.isEmpty else { return [] }

        var parts: [String] = []
        var start = 0
        var index = 0

        while index < characters.count {
            if characters[index] == "," {
                var look = index + 1
                while look < characters.count, characters[look] == " " || characters[look] == "\t" {
                    look += 1
                }
                var nameEnd = look
                while nameEnd < characters.count, isCookieNameCharacter(characters[nameEnd]) {
                    nameEnd += 1
                }
                if nameEnd > look, nameEnd < characters.count, characters[nameEnd] == "=" {
                    let part = String(characters[start..<index])
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if !part.isEmpty {
                        parts.append(part)
                    }
                    start = look
                    index = look
                    continue
                }
            }
            index += 1
        }

        let tail = String(characters[start..<characters.count])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty {
            parts.append(tail)
        }
        return parts
    }

    private static func isCookieNameCharacter(_ character: Character) -> Bool {
        guard character.unicodeScalars.count == 1, let scalar = character.unicodeScalars.first else {
            return false
        }
        if CharacterSet.alphanumerics.contains(scalar) {
            return true
        }
        return "!#$%&'*+-.^_`|~".unicodeScalars.contains(scalar)
    }

    private func upsert(_ cookie: StoredCookie) {
        if let index = cookies.firstIndex(where: {
            $0.name == cookie.name && $0.domain == cookie.domain && $0.path == cookie.path
        }) {
            cookies[index] = cookie
        } else {
            cookies.append(cookie)
        }
    }

    private func pruneExpired() {
        let now = Date()
        let before = cookies.count
        cookies.removeAll { cookie in
            guard let expiresAt = cookie.expiresAt else { return false }
            return expiresAt <= now
        }
        if cookies.count != before {
            persist()
        }
    }

    private func matchesHost(_ cookieDomain: String) -> Bool {
        domain(cookieDomain, matches: host)
    }

    private func domain(_ cookieDomain: String, matches targetHost: String) -> Bool {
        let normalized = cookieDomain.lowercased().hasPrefix(".")
            ? String(cookieDomain.lowercased().dropFirst())
            : cookieDomain.lowercased()
        guard !normalized.isEmpty, !targetHost.isEmpty else { return false }
        return targetHost == normalized || targetHost.hasSuffix(".\(normalized)")
    }

    private func path(_ requestPath: String, hasPrefix cookiePath: String) -> Bool {
        requestPath == cookiePath || requestPath.hasPrefix(cookiePath.hasSuffix("/") ? cookiePath : "\(cookiePath)/")
    }

    private var keychainQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
    }

    private func loadPersisted() {
        var query = keychainQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        guard
            SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
            let data = item as? Data,
            let decoded = try? JSONDecoder().decode([StoredCookie].self, from: data)
        else { return }
        cookies = decoded.filter { matchesHost($0.domain) }
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(cookies) else { return }

        let updateAttributes: [String: Any] = [kSecValueData as String: data]
        let updateStatus = SecItemUpdate(keychainQuery as CFDictionary, updateAttributes as CFDictionary)
        guard updateStatus == errSecItemNotFound else { return }

        var addQuery = keychainQuery
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        _ = SecItemAdd(addQuery as CFDictionary, nil)
    }
}
