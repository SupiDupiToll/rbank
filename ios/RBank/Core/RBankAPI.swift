import Foundation

actor RBankAPI {
    let baseURL: URL
    private let cookies: CookieStore
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(baseURL: URL, cookies: CookieStore) {
        self.baseURL = baseURL
        self.cookies = cookies

        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpCookieStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 25
        configuration.timeoutIntervalForResource = 45
        configuration.waitsForConnectivity = false
        self.session = URLSession(configuration: configuration)
        self.decoder = JSONDecoder.rbank
        self.encoder = JSONEncoder()
    }

    func send<T: Decodable>(
        _ path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        headers: [String: String] = [:]
    ) async throws -> T {
        let (data, _) = try await raw(path, method: method, body: body, headers: headers)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding(String(describing: error))
        }
    }

    func sendVoid(
        _ path: String,
        method: String = "POST",
        body: [String: Any]? = nil,
        headers: [String: String] = [:]
    ) async throws {
        _ = try await raw(path, method: method, body: body, headers: headers)
    }

    func raw(
        _ path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        headers: [String: String] = [:]
    ) async throws -> (Data, HTTPURLResponse) {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else {
            throw APIError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("RBank-iOS/1.0", forHTTPHeaderField: "User-Agent")

        if let body {
            do {
                request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
            } catch {
                throw APIError.decoding("Der Anfrageinhalt konnte nicht erstellt werden.")
            }
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let upperMethod = method.uppercased()
        if ["POST", "PUT", "PATCH", "DELETE"].contains(upperMethod) {
            request.setValue(origin, forHTTPHeaderField: "Origin")
            if let csrfToken = await cookies.value(for: "rbank-csrf") {
                request.setValue(csrfToken, forHTTPHeaderField: "x-csrf-token")
            }
        }

        if let cookieHeader = await cookies.cookieHeader(for: url) {
            request.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
        }

        for (name, value) in headers {
            request.setValue(value, forHTTPHeaderField: name)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.network("Keine Verbindung zu RBank. Prüfe deine Internetverbindung und versuche es erneut.")
        }

        await cookies.merge(response: response)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw mapError(status: httpResponse.statusCode, data: data)
        }

        return (data, httpResponse)
    }

    private var origin: String {
        var components = URLComponents()
        components.scheme = baseURL.scheme
        components.host = baseURL.host
        components.port = baseURL.port
        return components.string ?? "https://rbank.sdtoll.de"
    }

    private func mapError(status: Int, data: Data) -> APIError {
        let payload = try? decoder.decode(APIErrorPayload.self, from: data)
        // Der Checkout-Endpunkt antwortet bei falscher PIN mit HTTP 401 und
        // "remainingAttempts". Das ist eine PIN-Ablehnung, keine abgelaufene Sitzung.
        let isPINRejection = payload?.remainingAttempts != nil || payload?.lockedUntil != nil
        if status == 401, !isPINRejection {
            return .unauthorized
        }
        let message = payload?.error?.trimmingCharacters(in: .whitespacesAndNewlines)
        return .server(
            status: status,
            message: (message?.isEmpty == false ? message : nil) ?? "Anfrage fehlgeschlagen (HTTP \(status)).",
            remainingAttempts: payload?.remainingAttempts,
            lockedUntil: payload?.lockedUntil
        )
    }
}

extension String {
    var rbankURLComponent: String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return addingPercentEncoding(withAllowedCharacters: allowed) ?? self
    }
}
