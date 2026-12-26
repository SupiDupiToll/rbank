import SwiftUI
import UIKit

struct PaymentHubView: View {
    @Environment(AppModel.self) private var appModel

    @State private var showScanner = false
    @State private var showManualEntry = false
    @State private var manualCode = ""
    @State private var manualError: String?
    @State private var scannerMessage: String?
    @State private var showCopied = false
    @State private var pendingTarget: ScannedPaymentTarget?
    @State private var pendingWorkItem: DispatchWorkItem?

    private var canGeneratePersonalCode: Bool { !appModel.user.id.isEmpty }
    private var personalPayload: String {
        RBankPayloadParser.personalPayload(userId: appModel.user.id)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                scanSection
                personalCodeSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Zahlen")
        .navigationBarTitleDisplayMode(.large)
        .fullScreenCover(isPresented: $showScanner) {
            QRScannerScene(
                onCode: { code in
                    showScanner = false
                    showScannerMessage(nil)
                    scheduleTarget(from: code)
                }
            )
        }
        .sheet(isPresented: $showManualEntry) {
            manualEntrySheet
        }
        .sheet(item: $pendingTarget) { target in
            ScannedPaymentView(target: target)
                .environment(appModel)
        }
        .onDisappear {
            pendingWorkItem?.cancel()
            pendingWorkItem = nil
        }
    }

    // MARK: - Scannen

    private var scanSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("QR-Code scannen")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Scanne den RBank-Code einer Person, einer Spendenbox oder eines Händlers und bezahle direkt in der App.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let scannerMessage {
                MessageBanner(text: scannerMessage, tone: .warning)
            }

            Button {
                scannerMessage = nil
                showScanner = true
            } label: {
                Label("Scanner öffnen", systemImage: "qrcode.viewfinder")
            }
            .rbankPrimaryButton()

            Button {
                manualCode = ""
                manualError = nil
                showManualEntry = true
            } label: {
                Label("Code manuell eingeben", systemImage: "keyboard")
            }
            .rbankSecondaryButton()
        }
    }

    // MARK: - Eigener Code

    private var personalCodeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Dein Zahlungscode")

            SurfaceCard(padding: 20) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Andere RBank-Kunden scannen diesen Code, um dir Geld zu senden. Der Betrag und deine PIN werden beim Absender abgefragt.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)

                    if canGeneratePersonalCode {
                        QRCodeView(payload: personalPayload)
                            .frame(maxWidth: 260)
                            .frame(maxWidth: .infinity)
                            .accessibilityHint("Zeige diesen Code zum Empfangen einer Zahlung")

                        VStack(spacing: 10) {
                            InfoRow(label: "Empfänger", value: appModel.user.resolvedName)
                            InfoRow(label: "Kundennummer", value: appModel.user.customerId)
                        }

                        HStack(spacing: 10) {
                            Button {
                                UIPasteboard.general.string = personalPayload
                                showCopied = true
                                Task {
                                    try? await Task.sleep(nanoseconds: 2_000_000_000)
                                    showCopied = false
                                }
                            } label: {
                                Label(showCopied ? "Kopiert" : "Code kopieren", systemImage: showCopied ? "checkmark" : "doc.on.doc")
                            }
                            .rbankSecondaryButton()

                            ShareLink(item: personalPayload, subject: Text("RBank-Zahlungscode"), message: Text("Scanne diesen Code in der RBank-App, um mir Geld zu senden.")) {
                                Label("Teilen", systemImage: "square.and.arrow.up")
                            }
                            .rbankSecondaryButton()
                        }
                    } else {
                        MessageBanner(
                            text: "Dein Zahlungscode konnte nicht erstellt werden. Aktualisiere deine Daten und versuche es erneut.",
                            tone: .warning
                        )
                        Button("Daten aktualisieren") {
                            Task { await appModel.refreshProfile() }
                        }
                        .rbankSecondaryButton()
                    }
                }
            }
        }
    }

    // MARK: - Manuelle Eingabe

    private var manualEntrySheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Füge einen RBank-Zahlungscode, eine Zahlungs-URL oder einen Checkout-Code ein.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)

                TextField("RBANK:PAY:… oder pay_…", text: $manualCode)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(Color.rbankLabel)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.rbankSurface)
                    )
                    .accessibilityLabel("Zahlungscode")

                if let manualError {
                    MessageBanner(text: manualError, tone: .negative)
                }

                Button("Code öffnen") {
                    let trimmed = manualCode.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard let target = RBankPayloadParser.parse(trimmed, baseURL: AppConfig.baseURL) else {
                        manualError = "Das ist kein gültiger RBank-Zahlungscode."
                        return
                    }
                    showManualEntry = false
                    scheduleTarget(for: target, delay: 0.35)
                }
                .rbankPrimaryButton()
                .disabled(manualCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Spacer()
            }
            .padding(20)
            .background(Color.rbankGroupedBackground)
            .navigationTitle("Code eingeben")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Abbrechen") {
                        showManualEntry = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Gescannten Code verarbeiten

    private func showScannerMessage(_ text: String?) {
        scannerMessage = text
    }

    private func scheduleTarget(from rawCode: String) {
        guard let target = RBankPayloadParser.parse(rawCode, baseURL: AppConfig.baseURL) else {
            scannerMessage = "Kein gültiger RBank-Code erkannt. Bitte scanne einen RBank-Code oder gib ihn manuell ein."
            return
        }
        scheduleTarget(for: target, delay: 0.45)
    }

    private func scheduleTarget(for target: RBankPaymentTarget, delay: TimeInterval) {
        pendingWorkItem?.cancel()
        let item = DispatchWorkItem {
            switch target {
            case let .recipient(userId):
                pendingTarget = .recipient(userId: userId)
            case let .checkout(token):
                pendingTarget = .checkout(token: token)
            }
        }
        pendingWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }
}

// MARK: - Scanner-Vollbild

private struct QRScannerScene: View {
    let onCode: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var failureMessage: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            QRScannerView(
                onCode: { code in
                    onCode(code)
                },
                onFailure: { message in
                    failureMessage = message
                }
            )
            .ignoresSafeArea()

            if let failureMessage {
                VStack(spacing: 16) {
                    Image(systemName: "camera.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.white)
                        .accessibilityHidden(true)
                    Text(failureMessage)
                        .font(.body)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Button("Schließen") {
                        dismiss()
                    }
                    .rbankPrimaryButton()
                    .frame(maxWidth: 220)
                }
                .padding(28)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.rbankNavy.opacity(0.92))
                )
                .padding(24)
            } else {
                VStack {
                    HStack {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(Color.black.opacity(0.5)))
                        }
                        .accessibilityLabel("Scanner schließen")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    Spacer()

                    VStack(spacing: 8) {
                        Image(systemName: "qrcode.viewfinder")
                            .font(.title.weight(.semibold))
                            .foregroundStyle(Color.rbankCyan)
                            .accessibilityHidden(true)
                        Text("RBank-Code in den Rahmen halten")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                        Text("Der Code wird automatisch erkannt.")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.rbankNavy.opacity(0.88))
                    )
                    .padding(.bottom, 44)
                    .padding(.horizontal, 20)
                }
            }
        }
        .statusBarHidden(false)
    }
}

// MARK: - Ziel eines Scans

enum ScannedPaymentTarget: Identifiable {
    case recipient(userId: String)
    case checkout(token: String)

    var id: String {
        switch self {
        case let .recipient(userId): return "recipient-\(userId)"
        case let .checkout(token): return "checkout-\(token)"
        }
    }
}
