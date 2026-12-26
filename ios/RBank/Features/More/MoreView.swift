import SwiftUI

// MARK: - Mehr

struct MoreView: View {
    @Environment(AppModel.self) private var appModel

    private var user: UserProfile { appModel.user }
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                profileCard

                VStack(alignment: .leading, spacing: 10) {
                    RBankSectionTitle(title: "Banking")
                    SurfaceCard(padding: 0) {
                        VStack(spacing: 0) {
                            MoreNavigationRow(
                                icon: "chart.line.uptrend.xyaxis",
                                tone: .purple,
                                title: "Festgeld",
                                subtitle: "Anlagen, Zinsen und Auszahlung"
                            ) {
                                FestgeldListView()
                            }
                            menuDivider
                            MoreNavigationRow(
                                icon: "doc.text",
                                tone: .warning,
                                title: "Kredite",
                                subtitle: "Kredit beantragen und Raten zahlen"
                            ) {
                                LoansView()
                            }
                            menuDivider
                            MoreNavigationRow(
                                icon: "creditcard.fill",
                                tone: .accent,
                                title: "Karte",
                                subtitle: "Kartenguthaben aufladen und verwalten"
                            ) {
                                CardView()
                            }
                            menuDivider
                            MoreNavigationRow(
                                icon: "wallet.pass.fill",
                                tone: .accent,
                                title: "Family Card",
                                subtitle: "Apple Wallet und Live-Guthaben"
                            ) {
                                FamilyCardView()
                            }
                            menuDivider
                            MoreNavigationRow(
                                icon: "storefront",
                                tone: .positive,
                                title: "Händler",
                                subtitle: "Zahlungen prüfen und erstatten"
                            ) {
                                MerchantsView()
                            }
                            if user.donationsEnabled {
                                menuDivider
                                MoreNavigationRow(
                                    icon: "heart.fill",
                                    tone: .purple,
                                    title: "Spendenboxen",
                                    subtitle: "Boxen erstellen und Links teilen"
                                ) {
                                    DonationBoxesView()
                                }
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    RBankSectionTitle(title: "Service")
                    SurfaceCard(padding: 0) {
                        VStack(spacing: 0) {
                            MoreNavigationRow(
                                icon: "questionmark.circle.fill",
                                tone: .accent,
                                title: "Support",
                                subtitle: "Kontakt und Sicherheitshinweise"
                            ) {
                                SupportView()
                            }
                            menuDivider
                            MoreNavigationRow(
                                icon: "gearshape.fill",
                                tone: .neutral,
                                title: "Einstellungen",
                                subtitle: "Konto, Spendenboxen und Abmelden"
                            ) {
                                SettingsView()
                            }
                        }
                    }
                }

                Text("RBank für iOS · Version \(version)")
                    .font(.footnote)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Mehr")
        .navigationBarTitleDisplayMode(.large)
    }

    private var profileCard: some View {
        SurfaceCard(padding: 18) {
            HStack(alignment: .center, spacing: 14) {
                Text(user.initials)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(RBankGradients.navy))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(user.resolvedName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.rbankLabel)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Kundennummer \(user.customerId)")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    Text("Girokonto \(Money.euro(user.balanceCents)) · AirCoin \(Money.air(user.airBalance))")
                        .font(.caption)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var menuDivider: some View {
        Divider().padding(.leading, 68)
    }
}

private struct MoreNavigationRow<Destination: View>: View {
    let icon: String
    let tone: RBankTone
    let title: String
    let subtitle: String
    let destination: () -> Destination

    init(
        icon: String,
        tone: RBankTone = .accent,
        title: String,
        subtitle: String,
        @ViewBuilder destination: @escaping () -> Destination
    ) {
        self.icon = icon
        self.tone = tone
        self.title = title
        self.subtitle = subtitle
        self.destination = destination
    }

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                IconBadge(systemName: icon, tint: tone.foreground, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(Color.rbankLabel)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.rbankTertiaryLabel)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Einstellungen

struct SettingsView: View {
    @Environment(AppModel.self) private var appModel

    @State private var donationEnabled = false
    @State private var isSavingDonation = false
    @State private var donationMessage: String?
    @State private var donationError: String?
    @State private var showLogoutConfirmation = false
    @State private var externalURL: ExternalURL?

    private var user: UserProfile { appModel.user }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                accountSection
                donationSection
                webAccountSection
                logoutSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Einstellungen")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await appModel.refreshProfile()
            if !isSavingDonation {
                donationEnabled = appModel.user.donationsEnabled
            }
        }
        .onAppear {
            donationEnabled = appModel.user.donationsEnabled
        }
        .onChange(of: appModel.user.donationsEnabled) { _, newValue in
            if !isSavingDonation {
                donationEnabled = newValue
            }
        }
        .onChange(of: donationEnabled) { oldValue, newValue in
            guard newValue != appModel.user.donationsEnabled, !isSavingDonation else { return }
            Task { await saveDonationSetting(newValue: newValue, previousValue: oldValue) }
        }
        .confirmationDialog(
            "Abmelden?",
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Abmelden", role: .destructive) {
                Task { await appModel.logout() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die gespeicherte Sitzung wird auf diesem Gerät gelöscht. Zum erneuten Anmelden brauchst du deine Zugangsdaten.")
        }
        .sheet(item: $externalURL) { item in
            SafariSheet(url: item.url)
                .ignoresSafeArea()
        }
    }

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            RBankSectionTitle(title: "Konto")
            SurfaceCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        Text(user.initials)
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(RBankGradients.navy))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(user.resolvedName)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Color.rbankLabel)
                            Text("Kundennummer \(user.customerId)")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(Color.rbankSecondaryLabel)
                        }
                    }
                    Divider()
                    InfoRow(label: "Girokonto", value: Money.euro(user.balanceCents))
                    InfoRow(label: "AirCoin", value: Money.air(user.airBalance))
                }
            }
        }
    }

    private var donationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            RBankSectionTitle(title: "Spendenboxen")

            SurfaceCard(padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $donationEnabled) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Spendenboxen anzeigen")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Color.rbankLabel)
                            Text("Blendet den Bereich Spendenboxen in der App ein. Dort erstellst du eigene Boxen und siehst Boxen anderer Kunden.")
                                .font(.footnote)
                                .foregroundStyle(Color.rbankSecondaryLabel)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .tint(Color.rbankAccent)
                    .disabled(isSavingDonation)

                    if isSavingDonation {
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                            Text("Einstellung wird gespeichert…")
                                .font(.footnote)
                                .foregroundStyle(Color.rbankSecondaryLabel)
                        }
                    }

                    if let donationMessage {
                        MessageBanner(text: donationMessage, tone: .positive)
                    }
                    if let donationError {
                        MessageBanner(text: donationError, tone: .negative)
                    }
                }
            }
        }
    }

    private var webAccountSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            RBankSectionTitle(title: "Anmeldung & Sicherheit")

            SurfaceCard(padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("E-Mail-Adresse, Passwort und Anmeldemethoden verwaltest du in deinem Online-Banking-Konto. Öffne die Kontoeinstellungen im Browser; dort meldest du dich gegebenenfalls erneut an.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        externalURL = ExternalURL(url: AppConfig.baseURL.appendingPathComponent("dashboard/settings"))
                    } label: {
                        Label("Kontoeinstellungen öffnen", systemImage: "safari")
                    }
                    .rbankSecondaryButton()

                    Button {
                        externalURL = ExternalURL(url: AppConfig.baseURL.appendingPathComponent("dashboard/support"))
                    } label: {
                        Label("Hilfe im Online-Banking", systemImage: "questionmark.circle")
                    }
                    .rbankSecondaryButton()
                }
            }
        }
    }

    private var logoutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(role: .destructive) {
                showLogoutConfirmation = true
            } label: {
                Label("Abmelden", systemImage: "rectangle.portrait.and.arrow.right")
            }
            .rbankDestructiveButton()

            Text("RBank fragt dich niemals per Telefon, E-Mail oder SMS nach deiner PIN oder deinem Passwort.")
                .font(.footnote)
                .foregroundStyle(Color.rbankSecondaryLabel)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    private func saveDonationSetting(newValue: Bool, previousValue: Bool) async {
        isSavingDonation = true
        donationMessage = nil
        donationError = nil
        defer { isSavingDonation = false }

        do {
            try await appModel.setDonationBoxesEnabled(newValue)
            donationMessage = newValue
                ? "Spendenboxen sind jetzt in der App sichtbar."
                : "Spendenboxen sind ausgeblendet."
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            donationEnabled = previousValue
            donationError = error.rbankMessage
        }
    }
}

// MARK: - Support

struct SupportView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Wir helfen dir")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Color.rbankLabel)
                    Text("Bei Fragen zu deinem Konto, Festgeld, Krediten, der Family Card und AirCoin.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }

                channelCard(
                    icon: "envelope.fill",
                    title: "E-Mail",
                    value: AppConfig.supportEmail,
                    description: "Antwort innerhalb von 24 Stunden an Werktagen.",
                    actionTitle: "E-Mail schreiben",
                    actionIcon: "paperplane.fill"
                ) {
                    openEmail()
                }

                channelCard(
                    icon: "phone.fill",
                    title: "Telefon",
                    value: AppConfig.supportPhoneDisplay,
                    description: "Montag bis Freitag, 9:00–18:00 Uhr.",
                    actionTitle: "Anrufen",
                    actionIcon: "phone.fill"
                ) {
                    openURL(AppConfig.supportPhoneURL)
                }

                SurfaceCard(padding: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Sicherheit", systemImage: "lock.shield.fill")
                            .font(.headline)
                            .foregroundStyle(Color.rbankAccent)
                        Text("RBank fragt niemals per Telefon, E-Mail oder SMS nach deiner PIN oder deinem Passwort. Gib Zugangsdaten ausschließlich in der RBank-App oder im Online-Banking ein.")
                            .font(.subheadline)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Text("Der Chat ist derzeit nur im Online-Banking verfügbar.")
                    .font(.footnote)
                    .foregroundStyle(Color.rbankSecondaryLabel)
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Support")
        .navigationBarTitleDisplayMode(.large)
    }

    private func channelCard(
        icon: String,
        title: String,
        value: String,
        description: String,
        actionTitle: String,
        actionIcon: String,
        action: @escaping () -> Void
    ) -> some View {
        SurfaceCard(padding: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    IconBadge(systemName: icon, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.rbankSecondaryLabel)
                        Text(value)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                            .textSelection(.enabled)
                    }
                }
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: action) {
                    Label(actionTitle, systemImage: actionIcon)
                }
                .rbankSecondaryButton()
            }
        }
    }

    private func openEmail() {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = AppConfig.supportEmail
        components.queryItems = [URLQueryItem(name: "subject", value: "Support-Anfrage RBank")]
        if let url = components.url {
            openURL(url)
        }
    }
}
