import SwiftUI
import UIKit

struct DonationBoxesView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openURL) private var openURL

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
            if let url = box.url { openURL(url) }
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
            if let url = box.url { openURL(url) }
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
