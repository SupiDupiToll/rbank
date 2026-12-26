import SwiftUI
import UIKit

struct DonationBoxesView: View {
    @Environment(AppModel.self) private var appModel

    @State private var boxes: [DonationBox] = []
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var newName = ""
    @State private var isCreating = false
    @State private var message: String?
    @State private var errorMessage: String?
    @State private var renameCandidate: DonationBox?
    @State private var renameText = ""
    @State private var showRenameAlert = false
    @State private var deleteCandidate: DonationBox?
    @State private var isWorking = false
    @State private var selectedBox: DonationBox?

    private var ownBoxes: [DonationBox] {
        boxes.filter { $0.ownerCustomerId == appModel.user.customerId }
    }
    private var networkBoxes: [DonationBox] {
        boxes.filter { $0.ownerCustomerId != appModel.user.customerId }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                if isLoading && boxes.isEmpty {
                    LoadingCard(rows: 3)
                } else if let loadError, boxes.isEmpty {
                    ErrorStateView(message: loadError) {
                        Task { await loadBoxes() }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 36)
                } else {
                    if let loadError {
                        MessageBanner(text: loadError, tone: .warning)
                    }
                    if let message {
                        MessageBanner(text: message, tone: .positive)
                    }
                    if let errorMessage {
                        MessageBanner(text: errorMessage, tone: .negative)
                    }

                    createSection
                    ownSection
                    networkSection
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 36)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Spendenboxen")
        .navigationBarTitleDisplayMode(.large)
        .rbankKeyboardDone()
        .refreshable {
            await loadBoxes()
        }
        .task {
            if boxes.isEmpty, loadError == nil {
                await loadBoxes()
            }
        }
        .sheet(item: $selectedBox) { box in
            DonationBoxDetailView(box: box)
                .environment(appModel)
        }
        .alert("Spendenbox umbenennen", isPresented: $showRenameAlert) {
            TextField("Name", text: $renameText)
            Button("Speichern") {
                guard let candidate = renameCandidate else { return }
                Task { await rename(candidate, to: renameText) }
            }
            Button("Abbrechen", role: .cancel) {
                renameCandidate = nil
            }
        } message: {
            Text("Der Link ändert sich, wenn du den Namen änderst.")
        }
        .confirmationDialog(
            "Spendenbox löschen?",
            isPresented: Binding(
                get: { deleteCandidate != nil },
                set: { if !$0 { deleteCandidate = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Löschen", role: .destructive) {
                if let candidate = deleteCandidate {
                    Task { await delete(candidate) }
                }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            if let candidate = deleteCandidate {
                Text("Die Spendenbox „\(candidate.name)“ wird gelöscht. Der Link funktioniert danach nicht mehr.")
            }
        }
    }

    // MARK: - Neue Spendenbox

    private var createSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Neue Spendenbox erstellen")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Erstelle einen persönlichen Link, den du teilen kannst, um Spenden zu sammeln.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SurfaceCard(padding: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("z. B. Klassenfahrt 2026", text: $newName)
                        .foregroundStyle(Color.rbankLabel)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 52)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.rbankFill)
                        )
                        .onChange(of: newName) { _, newValue in
                            let limited = RBankValidators.limitedText(newValue, limit: 80)
                            if limited != newValue { newName = limited }
                        }
                        .accessibilityLabel("Name der Spendenbox")

                    Button {
                        Task { await create() }
                    } label: {
                        if isCreating {
                            HStack(spacing: 10) {
                                ProgressView()
                                    .tint(Color.rbankOnAccent)
                                Text("Wird erstellt…")
                            }
                        } else {
                            Label("Spendenbox erstellen", systemImage: "plus")
                        }
                    }
                    .rbankPrimaryButton()
                    .disabled(isCreating || newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    // MARK: - Eigene Boxen

    private var ownSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Deine Boxen")

            if ownBoxes.isEmpty {
                SurfaceCard(padding: 18) {
                    Text("Noch keine eigene Spendenbox. Erstelle oben deine erste Box und teile den Link.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                ForEach(ownBoxes) { box in
                    SurfaceCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            boxHeader(box)
                            ownActionRow(box)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Netzwerk

    private var networkSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            RBankSectionTitle(title: "Netzwerk")

            if networkBoxes.isEmpty {
                SurfaceCard(padding: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Keine weiteren Spendenboxen")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        Text("Sobald andere Kunden eine Spendenbox erstellen, erscheint sie hier.")
                            .font(.subheadline)
                            .foregroundStyle(Color.rbankSecondaryLabel)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else {
                ForEach(networkBoxes) { box in
                    SurfaceCard(padding: 16) {
                        VStack(alignment: .leading, spacing: 10) {
                            boxHeader(box)
                            networkActionRow(box)
                        }
                    }
                }
            }
        }
    }

    private func boxHeader(_ box: DonationBox) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(box.name)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.rbankLabel)
                .fixedSize(horizontal: false, vertical: true)
            Text("von \(box.ownerName) · #\(box.ownerCustomerId)")
                .font(.caption)
                .foregroundStyle(Color.rbankSecondaryLabel)
            Text("Erstellt am \(RBankFormat.date(box.createdAt))")
                .font(.caption)
                .foregroundStyle(Color.rbankSecondaryLabel)
            Text(box.link)
                .font(.footnote)
                .foregroundStyle(Color.rbankAccent)
                .lineLimit(2)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
    }

    private func ownActionRow(_ box: DonationBox) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ownActionButtons(box)
            }
            VStack(alignment: .leading, spacing: 8) {
                ownActionButtons(box)
            }
        }
    }

    @ViewBuilder
    private func ownActionButtons(_ box: DonationBox) -> some View {
        compactButton(title: "Öffnen", icon: "arrow.up.right.square", tint: .rbankAccent) {
            selectedBox = box
        }
        compactButton(title: "Link kopieren", icon: "doc.on.doc", tint: .rbankAccent) {
            copy(box)
        }
        compactButton(title: "Umbenennen", icon: "pencil", tint: .rbankAccent) {
            openRename(box)
        }
        compactButton(title: "Löschen", icon: "trash", tint: .rbankNegative) {
            deleteCandidate = box
        }
    }

    private func networkActionRow(_ box: DonationBox) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                networkActionButtons(box)
            }
            VStack(alignment: .leading, spacing: 8) {
                networkActionButtons(box)
            }
        }
    }

    @ViewBuilder
    private func networkActionButtons(_ box: DonationBox) -> some View {
        compactButton(title: "Öffnen", icon: "arrow.up.right.square", tint: .rbankAccent) {
            selectedBox = box
        }
        compactButton(title: "Link kopieren", icon: "doc.on.doc", tint: .rbankAccent) {
            copy(box)
        }
    }

    private func compactButton(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(Capsule().fill(tint.opacity(0.12)))
        }
        .buttonStyle(.plain)
        .disabled(isWorking)
    }

    // MARK: - Aktionen

    private func copy(_ box: DonationBox) {
        UIPasteboard.general.string = box.link
        errorMessage = nil
        message = "Link kopiert."
    }

    private func openRename(_ box: DonationBox) {
        renameCandidate = box
        renameText = box.name
        showRenameAlert = true
    }

    private func loadBoxes() async {
        isLoading = true
        loadError = nil
        do {
            boxes = try await appModel.api.donationBoxes()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            loadError = error.rbankMessage
        }
        isLoading = false
    }

    private func create() async {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            errorMessage = "Bitte einen Namen für die Spendenbox eingeben."
            return
        }
        isCreating = true
        message = nil
        errorMessage = nil
        defer { isCreating = false }

        do {
            let box = try await appModel.api.createDonationBox(name: name)
            boxes.insert(box, at: 0)
            newName = ""
            hideKeyboard()
            message = "Spendenbox wurde erstellt."
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }

    private func rename(_ box: DonationBox, to rawName: String) async {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        renameCandidate = nil
        guard !name.isEmpty else {
            errorMessage = "Bitte einen Namen für die Spendenbox eingeben."
            return
        }
        guard name != box.name else { return }

        isWorking = true
        message = nil
        errorMessage = nil
        defer { isWorking = false }

        do {
            let updated = try await appModel.api.renameDonationBox(id: box.id, name: name)
            if let index = boxes.firstIndex(where: { $0.id == box.id }) {
                boxes[index] = updated
            }
            message = "Spendenbox wurde umbenannt."
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }

    private func delete(_ box: DonationBox) async {
        deleteCandidate = nil
        isWorking = true
        message = nil
        errorMessage = nil
        defer { isWorking = false }

        do {
            try await appModel.api.deleteDonationBox(id: box.id)
            boxes.removeAll { $0.id == box.id }
            message = "Spendenbox „\(box.name)“ wurde gelöscht."
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            errorMessage = error.rbankMessage
        }
    }
}

// MARK: - Spendenbox-Detail

private struct DonationBoxDetailView: View {
    let box: DonationBox

    @Environment(AppModel.self) private var appModel
    @Environment(\.dismiss) private var dismiss

    @State private var amountText = ""
    @State private var note = ""
    @State private var pin = ""
    @State private var message: String?
    @State private var remainingAttempts: Int?
    @State private var isSubmitting = false
    @State private var didSucceed = false
    @State private var paidCents: Int?
    @State private var linkCopied = false

    private var amountCents: Int? { Money.parseCents(amountText) }
    private var amountError: String? {
        guard let cents = amountCents else {
            return amountText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : "Bitte einen gültigen Betrag eingeben."
        }
        guard cents > 0 else { return "Bitte einen gültigen Betrag eingeben." }
        guard cents <= 100_000_000 else { return "Der Betrag ist zu hoch." }
        guard cents <= appModel.user.balanceCents else { return "Der verfügbare Kontostand reicht nicht aus." }
        return nil
    }
    private var isOwnBox: Bool { box.ownerCustomerId == appModel.user.customerId }
    private var displayMessage: String? {
        guard let message else { return nil }
        if let remainingAttempts {
            return "\(message) Noch \(remainingAttempts) Versuche."
        }
        return message
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rbankGroupedBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if didSucceed {
                            successContent
                        } else {
                            header
                            linkCard
                            if isOwnBox {
                                ownHint
                            } else {
                                donationForm
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(box.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(didSucceed ? "Fertig" : "Schließen") {
                        dismiss()
                    }
                    .disabled(isSubmitting)
                }
            }
            .rbankKeyboardDone()
        }
        .interactiveDismissDisabled(isSubmitting)
        .sensoryFeedback(.success, trigger: didSucceed)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(box.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(Color.rbankLabel)
                .fixedSize(horizontal: false, vertical: true)
            Text("von \(box.ownerName) · #\(box.ownerCustomerId)")
                .font(.subheadline)
                .foregroundStyle(Color.rbankSecondaryLabel)
            Text("Erstellt am \(RBankFormat.date(box.createdAt))")
                .font(.caption)
                .foregroundStyle(Color.rbankSecondaryLabel)
        }
    }

    private var linkCard: some View {
        SurfaceCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Link zur Spendenbox")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                Text(box.link)
                    .font(.footnote)
                    .foregroundStyle(Color.rbankAccent)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Button {
                        UIPasteboard.general.string = box.link
                        linkCopied = true
                        Task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            linkCopied = false
                        }
                    } label: {
                        Label(linkCopied ? "Kopiert" : "Link kopieren", systemImage: linkCopied ? "checkmark" : "doc.on.doc")
                    }
                    .rbankSecondaryButton()

                    ShareLink(
                        item: box.link,
                        subject: Text("RBank Spendenbox"),
                        message: Text("Spende für \(box.name) über meine RBank-Spendenbox.")
                    ) {
                        Label("Teilen", systemImage: "square.and.arrow.up")
                    }
                    .rbankSecondaryButton()
                }
            }
        }
    }

    private var ownHint: some View {
        SurfaceCard(padding: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Deine Spendenbox")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.rbankLabel)
                Text("Teile den Link, damit andere RBank-Kunden für deine Box spenden können. Eigene Spenden sind nicht möglich.")
                    .font(.subheadline)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var donationForm: some View {
        VStack(alignment: .leading, spacing: 16) {
            SurfaceCard(padding: 18) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Betrag")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        AmountField(title: "Spendenbetrag in Euro", currencyLabel: "€", text: $amountText)
                            .onChange(of: amountText) { _, _ in
                                message = nil
                                remainingAttempts = nil
                            }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Nachricht (optional)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.rbankLabel)
                        TextField("z. B. Viel Erfolg!", text: $note)
                            .foregroundStyle(Color.rbankLabel)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 52)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.rbankFill)
                            )
                            .onChange(of: note) { _, newValue in
                                let limited = RBankValidators.limitedText(newValue, limit: 120)
                                if limited != newValue { note = limited }
                            }
                            .accessibilityLabel("Nachricht")
                    }

                    InfoRow(label: "Verfügbar", value: Money.euro(max(0, appModel.user.balanceCents)))

                    if let amountError {
                        MessageBanner(text: amountError, tone: .warning)
                    }
                }
            }

            SurfaceCard(padding: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Mit PIN bestätigen")
                        .font(.headline)
                        .foregroundStyle(Color.rbankLabel)
                    Text("Gib deine 4- bis 6-stellige Zahlungs-PIN ein.")
                        .font(.subheadline)
                        .foregroundStyle(Color.rbankSecondaryLabel)
                    PinField(title: "PIN eingeben", pin: $pin)
                        .onChange(of: pin) { _, _ in
                            message = nil
                            remainingAttempts = nil
                        }
                    if let displayMessage {
                        MessageBanner(text: displayMessage, tone: .negative)
                    }
                }
            }

            Button {
                Task { await donate() }
            } label: {
                if isSubmitting {
                    HStack(spacing: 10) {
                        ProgressView()
                            .tint(Color.rbankOnAccent)
                        Text("Spende wird geprüft…")
                    }
                } else {
                    Text("Jetzt spenden")
                }
            }
            .rbankPrimaryButton()
            .disabled(
                isSubmitting
                    || !RBankValidators.isPIN(pin)
                    || amountError != nil
                    || (amountCents ?? 0) <= 0
            )
        }
    }

    private var successContent: some View {
        VStack(spacing: 20) {
            IconBadge(systemName: "checkmark.circle.fill", tint: .rbankPositive, size: 72)

            VStack(spacing: 8) {
                Text("Spende erfolgreich")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.rbankLabel)
                Text("\(Money.euro(paidCents ?? 0)) wurde an \(box.name) gespendet.")
                    .font(.body)
                    .foregroundStyle(Color.rbankSecondaryLabel)
                    .multilineTextAlignment(.center)
            }

            Button("Fertig") {
                dismiss()
            }
            .rbankPrimaryButton()
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
    }

    private func donate() async {
        guard RBankValidators.isPIN(pin) else {
            message = "Bitte die 4- bis 6-stellige PIN eingeben."
            return
        }
        if let amountError {
            message = amountError
            return
        }
        guard let cents = amountCents, cents > 0 else {
            message = "Bitte einen gültigen Betrag eingeben."
            return
        }

        isSubmitting = true
        message = nil
        remainingAttempts = nil
        defer { isSubmitting = false }

        do {
            let token = try await appModel.api.startDonationBoxCheckout(
                slug: box.slug,
                amountCents: cents,
                description: note.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
            )
            _ = try await appModel.api.confirmCheckout(token: token, pin: pin)
            pin = ""
            paidCents = cents
            didSucceed = true
            await appModel.refreshProfile()
            appModel.dataDidChange()
        } catch {
            if await appModel.handleSessionExpiry(error) { return }
            message = error.rbankMessage
            remainingAttempts = error.rbankRemainingAttempts
        }
    }
}
