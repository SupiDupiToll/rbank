import Foundation
import Observation
import WebKit

enum AppPhase: Equatable {
    case loading
    case signedOut
    case pinSetup
    case signedIn
}

enum AppTab: Hashable {
    case overview
    case pay
    case scan
    case activity
    case more
}

@MainActor
@Observable
final class AppModel {
    private(set) var phase: AppPhase = .loading
    var selectedTab: AppTab = .overview
    var loginNotice: String?
    private(set) var dataRevision = 0
    private(set) var profile: UserProfile?

    let api: RBankAPI
    private let cookies: CookieStore
    private var hasRestored = false

    init() {
        let cookies = CookieStore(baseURL: AppConfig.baseURL)
        self.cookies = cookies
        self.api = RBankAPI(baseURL: AppConfig.baseURL, cookies: cookies)
    }

    var user: UserProfile { profile ?? .empty }
    var isSignedIn: Bool { phase == .signedIn }

    func restoreSession() async {
        guard !hasRestored else { return }
        hasRestored = true
        phase = .loading

        await cookies.loadFromWebKit()
        do {
            let profile = try await api.me()
            self.profile = profile
            loginNotice = nil
            phase = profile.hasPaymentPin ? .signedIn : .pinSetup
        } catch {
            phase = .signedOut
            if let apiError = error as? APIError, case let .network(message) = apiError {
                loginNotice = message
            }
        }
    }

    /// Schließt die Anmeldung aus `ASWebAuthenticationSession` ab: Der
    /// Einmalcode wird gegen die Sitzungscookies getauscht, danach wird das
    /// Profil geladen. Die Cookies landen über `Set-Cookie` im `CookieStore`.
    func completeBrowserLogin(code: String) async {
        do {
            try await exchangeIosLoginWithRetry(code: code)
            let profile = try await loadProfileWithRetry()
            self.profile = profile
            loginNotice = nil
            phase = profile.hasPaymentPin ? .signedIn : .pinSetup
        } catch {
            phase = .signedOut
            if let apiError = error as? APIError, !apiError.isUnauthorized {
                loginNotice = apiError.userMessage
            } else {
                loginNotice = "Die Anmeldung wurde nicht abgeschlossen. Bitte versuche es erneut."
            }
        }
    }

    /// Ein kurzer Netzwerkfehler direkt nach der Browser-Anmeldung soll nicht
    /// zu einem erneuten Login zwingen. Der Einmalcode bleibt auf dem Server
    /// 180 Sekunden gültig und kann deshalb gefahrlos wiederholt werden.
    private func exchangeIosLoginWithRetry(code: String) async throws {
        do {
            try await api.exchangeIosLogin(code: code)
        } catch {
            guard (error as? APIError)?.isNetwork == true else { throw error }
            try? await Task.sleep(nanoseconds: 600_000_000)
            try await api.exchangeIosLogin(code: code)
        }
    }

    private func loadProfileWithRetry() async throws -> UserProfile {
        do {
            return try await api.me()
        } catch {
            guard (error as? APIError)?.isNetwork == true else { throw error }
            try? await Task.sleep(nanoseconds: 600_000_000)
            return try await api.me()
        }
    }

    func showAdminNotice() {
        loginNotice = "Dieses Konto ist ein Admin-Konto. Die iOS-App unterstützt nur Kundenkonten."
    }

    /// Rufende Ansichten laden ihre Daten neu, nachdem sich Kontostand oder Verträge geändert haben.
    func dataDidChange() {
        dataRevision += 1
    }

    /// Übernimmt einen frisch geladenen Profilstand, ohne ihn erneut abzurufen.
    func updateProfile(_ profile: UserProfile) {
        self.profile = profile
        if profile.hasPaymentPin, phase == .signedIn {
            return
        }
        if !profile.hasPaymentPin, phase == .signedIn {
            phase = .pinSetup
        }
    }

    func refreshProfile() async {
        do {
            let profile = try await api.me()
            self.profile = profile
            if !profile.hasPaymentPin, phase == .signedIn {
                phase = .pinSetup
            }
        } catch {
            if error.isRBankUnauthorized {
                await logout()
            }
        }
    }

    func refreshProfileAfterPinSetup() async throws {
        let profile = try await api.me()
        self.profile = profile
        guard profile.hasPaymentPin else {
            throw APIError.server(
                status: 400,
                message: "Die PIN wurde noch nicht gespeichert. Bitte versuche es erneut.",
                remainingAttempts: nil,
                lockedUntil: nil
            )
        }
        phase = .signedIn
    }

    func logout() async {
        await cookies.clear()
        URLCache.shared.removeAllCachedResponses()
        profile = nil
        selectedTab = .overview
        loginNotice = nil
        phase = .signedOut
    }

    func setDonationBoxesEnabled(_ enabled: Bool) async throws {
        let resolved = try await api.updateDonationBoxesList(enabled: enabled)
        if var updated = profile {
            updated.showDonationBoxesList = resolved
            profile = updated
        }
    }

    /// Gibt `true` zurück, wenn die Sitzung abgelaufen ist und der Nutzer abgemeldet wurde.
    @discardableResult
    func handleSessionExpiry(_ error: Error) async -> Bool {
        guard error.isRBankUnauthorized else { return false }
        await logout()
        return true
    }
}
