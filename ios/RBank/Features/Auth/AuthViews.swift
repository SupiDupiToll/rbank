import AuthenticationServices
import SwiftUI
import UIKit

struct LaunchView: View {
    var body: some View {
        ZStack {
            RBankGradients.navy.ignoresSafeArea()
            RBankGradients.navyGlow.ignoresSafeArea()

            VStack(spacing: 18) {
                RBankMark(size: 76)
                Text("RBank")
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .foregroundStyle(.white)
                ProgressView()
                    .tint(Color.rbankCyan)
                    .padding(.top, 6)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("RBank wird geladen")
    }
}

struct LoginView: View {
    @Environment(AppModel.self) private var appModel
    @State private var loginSession: BrowserLoginSession?
    @State private var isLoggingIn = false
    @State private var didRetryLogin = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 32)

            VStack(spacing: 14) {
                RBankMark(size: 80)
                Text("RBank")
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Online Banking")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }

            Spacer(minLength: 32)

            VStack(spacing: 14) {
                if let notice = appModel.loginNotice {
                    MessageBanner(text: notice, tone: .negative)
                }

                Button {
                    didRetryLogin = false
                    startLogin()
                } label: {
                    Label("Anmelden", systemImage: "person.crop.circle.fill")
                }
                .rbankPrimaryButton()
                .disabled(isLoggingIn)

                Text("Mit Passkey, E-Mail oder Passwort. RBank fragt nie nach deiner PIN.")
                    .font(.footnote)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.rbankGroupedBackground.ignoresSafeArea())
        .overlay {
            if isLoggingIn {
                LoginInProgressView {
                    loginSession?.cancel()
                }
            }
        }
    }

    private func startLogin() {
        let session = BrowserLoginSession()
        loginSession = session
        isLoggingIn = true
        session.start(
            onCode: { code in
                Task {
                    await appModel.completeBrowserLogin(code: code)
                    finishLogin()
                }
            },
            onAdmin: {
                appModel.showAdminNotice()
                finishLogin()
            },
            onCancel: {
                finishLogin()
            },
            onFailure: { message, retryable in
                if retryable, !didRetryLogin {
                    // Der Systembrowser braucht beim ersten Start manchmal einen
                    // zweiten Versuch. Einmal automatisch wiederholen, statt
                    // einen Fehler anzuzeigen.
                    didRetryLogin = true
                    finishLogin()
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 500_000_000)
                        startLogin()
                    }
                } else {
                    appModel.loginNotice = message
                    finishLogin()
                }
            }
        )
    }

    private func finishLogin() {
        isLoggingIn = false
        loginSession = nil
    }
}

private struct LoginInProgressView: View {
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            Color.rbankGroupedBackground.ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView()
                    .controlSize(.large)
                Text("Anmeldung läuft …")
                    .font(.headline)
                    .foregroundStyle(Color.rbankLabel)
                Button("Abbrechen", action: onCancel)
                    .buttonStyle(.bordered)
            }
            .padding(28)
        }
    }
}

/// Öffnet die RBank-Anmeldung in `ASWebAuthenticationSession`.
///
/// Die Anmeldung läuft im Systembrowser-Kontext. Passkeys (WebAuthn)
/// funktionieren dort ohne Associated-Domains-Entitlement, also auch in
/// LiveContainer und bei Sideload-Signaturen. Nach der Anmeldung leitet der
/// Server auf `rbank://auth/callback?code=…` um; die App tauscht den Code
/// gegen die Sitzungscookies.
final class BrowserLoginSession: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var session: ASWebAuthenticationSession?

    func start(
        onCode: @escaping (String) -> Void,
        onAdmin: @escaping () -> Void,
        onCancel: @escaping () -> Void,
        onFailure: @escaping (_ message: String, _ retryable: Bool) -> Void
    ) {
        var components = URLComponents(
            url: AppConfig.baseURL.appendingPathComponent("login"),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [URLQueryItem(name: "redirect", value: "/auth/ios")]
        guard let url = components?.url else {
            onFailure("Die Anmeldeseite konnte nicht geöffnet werden.", false)
            return
        }

        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: "rbank") { callbackURL, error in
            DispatchQueue.main.async {
                self.session = nil

                if let error {
                    if let authError = error as? ASWebAuthenticationSessionError, authError.code == .canceledLogin {
                        onCancel()
                    } else {
                        onFailure("Die Anmeldung konnte nicht geöffnet werden. Prüfe deine Internetverbindung.", true)
                    }
                    return
                }

                guard
                    let callbackURL,
                    let items = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)?.queryItems
                else {
                    onFailure("Die Anmeldung wurde nicht abgeschlossen. Bitte versuche es erneut.", false)
                    return
                }

                if let code = items.first(where: { $0.name == "code" })?.value, !code.isEmpty {
                    onCode(code)
                } else if items.first(where: { $0.name == "error" })?.value == "admin" {
                    onAdmin()
                } else {
                    onFailure("Die Anmeldung wurde nicht abgeschlossen. Bitte versuche es erneut.", false)
                }
            }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = true
        self.session = session
        if !session.start() {
            self.session = nil
            onFailure("Die Anmeldung konnte nicht geöffnet werden.", true)
        }
    }

    func cancel() {
        session?.cancel()
        session = nil
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
        if let keyWindow = windows.first(where: { $0.isKeyWindow }) {
            return keyWindow
        }
        return windows.first ?? ASPresentationAnchor()
    }
}

struct PinSetupView: View {
    @Environment(AppModel.self) private var appModel
    @State private var pin = ""
    @State private var confirmationPin = ""
    @State private var errorMessage: String?
    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 14) {
                        IconBadge(systemName: "lock.shield.fill", size: 56)
                        Text("Zahlungs-PIN einrichten")
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(Color.rbankLabel)
                        Text("Mit deiner PIN bestätigst du Überweisungen, QR-Zahlungen und das Aufladen deiner Karte. Sie ist unabhängig von deinem Passwort.")
                            .font(.body)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Neue PIN")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        PinField(title: "PIN eingeben", pin: $pin)
                        Text("4 bis 6 Ziffern")
                            .font(.footnote)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("PIN wiederholen")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        PinField(title: "PIN wiederholen", pin: $confirmationPin)
                    }

                    if let errorMessage {
                        MessageBanner(text: errorMessage, tone: .negative)
                    }

                    Button {
                        Task { await submit() }
                    } label: {
                        if isSubmitting {
                            ProgressView()
                                .tint(Color.rbankOnAccent)
                        } else {
                            Text("PIN speichern")
                        }
                    }
                    .rbankPrimaryButton()
                    .disabled(isSubmitting || pin.isEmpty || confirmationPin.isEmpty)

                    Text("Teile deine PIN niemals mit anderen. RBank fragt dich nie am Telefon, per E-Mail oder SMS danach.")
                        .font(.footnote)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.rbankGroupedBackground)
            .navigationTitle("PIN einrichten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Abmelden") {
                        Task { await appModel.logout() }
                    }
                }
            }
            .rbankKeyboardDone()
        }
    }

    private func submit() async {
        errorMessage = nil
        guard RBankValidators.isPIN(pin) else {
            errorMessage = "Die PIN muss 4 bis 6 Ziffern haben."
            return
        }
        guard pin == confirmationPin else {
            errorMessage = "Die beiden PINs stimmen nicht überein."
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await appModel.api.setupPin(pin: pin, confirmationPin: confirmationPin)
            try await appModel.refreshProfileAfterPinSetup()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }
}
