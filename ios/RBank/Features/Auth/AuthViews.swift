import SwiftUI
import WebKit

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
    @State private var showWebLogin = false

    var body: some View {
        ZStack {
            RBankGradients.navy.ignoresSafeArea()
            RBankGradients.navyGlow.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 14) {
                    RBankMark(size: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("RBank")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                        Text("Online Banking")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.62))
                    }
                }

                Text("Banking, das dir gehört.")
                    .font(.system(.largeTitle, design: .default, weight: .bold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 44)

                Text("Zahlungen, die ankommen. Dein Girokonto, Festgeld, AirCoin und deine Karte an einem Ort.")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)

                HStack(spacing: 20) {
                    loginFact(icon: "arrow.left.arrow.right", text: "Sofort überweisen")
                    loginFact(icon: "qrcode.viewfinder", text: "QR-Code zahlen")
                    loginFact(icon: "lock.shield", text: "PIN-geschützt")
                }
                .padding(.top, 28)

                Spacer(minLength: 40)

                if let notice = appModel.loginNotice {
                    MessageBanner(text: notice, tone: .negative)
                        .padding(.bottom, 14)
                }

                Button {
                    showWebLogin = true
                } label: {
                    Label("Anmelden", systemImage: "lock.fill")
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.rbankNavy)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.rbankCyan)
                )

                Text("Du meldest dich in der geschützten RBank-Anmeldung an. RBank fragt niemals per Telefon, E-Mail oder SMS nach deiner PIN oder deinem Passwort.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)

                Text("Server: rbank.sdtoll.de")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.42))
                    .padding(.top, 8)
            }
            .padding(.horizontal, 24)
            .padding(.top, 56)
            .padding(.bottom, 28)
        }
        .fullScreenCover(isPresented: $showWebLogin) {
            WebLoginView(
                onFinished: {
                    showWebLogin = false
                    Task { await appModel.completeWebLogin() }
                },
                onAdminDetected: {
                    showWebLogin = false
                    Task {
                        await appModel.logout()
                        appModel.loginNotice = "Dieses Konto ist ein Admin-Konto. Die iOS-App unterstützt nur Kundenkonten."
                    }
                },
                onCancel: {
                    showWebLogin = false
                }
            )
        }
    }

    private func loginFact(icon: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.rbankCyan)
            Text(text)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct WebLoginView: View {
    let onFinished: () -> Void
    let onAdminDetected: () -> Void
    let onCancel: () -> Void

    @State private var errorMessage: String?
    @State private var reloadToken = 0

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rbankGroupedBackground.ignoresSafeArea()

                WebLoginWebView(
                    onFinished: onFinished,
                    onAdminDetected: onAdminDetected,
                    onFailure: { message in
                        errorMessage = message
                    }
                )
                .id(reloadToken)

                if let errorMessage {
                    Color.rbankGroupedBackground.ignoresSafeArea()
                    ErrorStateView(message: errorMessage) {
                        self.errorMessage = nil
                        reloadToken += 1
                    }
                }
            }
            .navigationTitle("RBank Anmeldung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Abbrechen", action: onCancel)
                }
            }
        }
    }
}

private struct WebLoginWebView: UIViewRepresentable {
    let onFinished: () -> Void
    let onAdminDetected: () -> Void
    let onFailure: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .systemBackground

        context.coordinator.webView = webView
        context.coordinator.loadLogin()
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: WebLoginWebView
        weak var webView: WKWebView?
        private var hasHandledResult = false

        init(parent: WebLoginWebView) {
            self.parent = parent
        }

        func loadLogin() {
            var components = URLComponents(
                url: AppConfig.baseURL.appendingPathComponent("login"),
                resolvingAgainstBaseURL: false
            )
            components?.queryItems = [URLQueryItem(name: "redirect", value: "/dashboard")]
            guard let url = components?.url else {
                parent.onFailure("Die Anmeldeseite konnte nicht geöffnet werden.")
                return
            }
            webView?.load(URLRequest(url: url))
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if let url = navigationAction.request.url, handleIfTerminal(url) {
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            if let url = webView.url {
                _ = handleIfTerminal(url)
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            reportFailure(error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            reportFailure(error)
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        private func handleIfTerminal(_ url: URL) -> Bool {
            guard let host = url.host?.lowercased(), host == AppConfig.baseURL.host?.lowercased() else {
                return false
            }
            let path = url.path.lowercased()
            if path == "/admin" || path.hasPrefix("/admin/") {
                finish { self.parent.onAdminDetected() }
                return true
            }
            if path == "/dashboard" || path.hasPrefix("/dashboard/") {
                finish { self.parent.onFinished() }
                return true
            }
            return false
        }

        private func finish(_ action: @escaping () -> Void) {
            guard !hasHandledResult else { return }
            hasHandledResult = true
            DispatchQueue.main.async(execute: action)
        }

        private func reportFailure(_ error: Error) {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
                return
            }
            parent.onFailure("Die Anmeldeseite konnte nicht geladen werden. Prüfe deine Internetverbindung.")
        }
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
