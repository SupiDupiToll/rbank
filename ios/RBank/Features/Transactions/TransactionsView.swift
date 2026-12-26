import SwiftUI

private enum TransactionFilter: String, CaseIterable, Identifiable {
    case all = "Alle"
    case incoming = "Eingang"
    case outgoing = "Ausgang"
    case air = "AirCoin"

    var id: String { rawValue }
}

private struct TransactionDayGroup: Identifiable {
    let id: Date
    let title: String
    let items: [BankTransaction]
}

struct TransactionsView: View {
    @Environment(AppModel.self) private var appModel
    @State private var searchText = ""
    @State private var filter: TransactionFilter = .all

    private var filteredTransactions: [BankTransaction] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return appModel.user.transactions.filter { transaction in
            let matchesFilter: Bool
            switch filter {
            case .all: matchesFilter = true
            case .incoming: matchesFilter = transaction.type == .incoming
            case .outgoing: matchesFilter = transaction.type == .outgoing
            case .air: matchesFilter = transaction.currency == .air
            }
            guard matchesFilter else { return false }
            guard !query.isEmpty else { return true }
            let haystack = [
                transaction.description,
                transaction.sourceLabel,
                transaction.currency.rawValue,
                Money.amount(transaction.amount, currency: transaction.currency)
            ].joined(separator: " ").lowercased()
            return haystack.contains(query)
        }
    }

    private var groups: [TransactionDayGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredTransactions) { transaction in
            calendar.startOfDay(for: transaction.date)
        }
        return grouped.keys.sorted(by: >).map { day in
            TransactionDayGroup(
                id: day,
                title: RBankFormat.relativeDayTitle(day),
                items: (grouped[day] ?? []).sorted { $0.date > $1.date }
            )
        }
    }

    var body: some View {
        List {
            Section {
                Picker("Filter", selection: $filter) {
                    ForEach(TransactionFilter.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                .listRowBackground(Color.clear)
            }

            if filteredTransactions.isEmpty {
                Section {
                    EmptyStateView(
                        icon: searchText.isEmpty && filter == .all ? "list.bullet.rectangle" : "magnifyingglass",
                        title: appModel.user.transactions.isEmpty ? "Noch keine Transaktionen" : "Keine Treffer",
                        message: appModel.user.transactions.isEmpty
                            ? "Deine Überweisungen, Zahlungen und Zinsen erscheinen hier."
                            : "Ändere den Suchbegriff oder wähle einen anderen Filter."
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            } else {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.items) { transaction in
                            TransactionRowView(transaction: transaction, showsTime: true)
                                .listRowBackground(Color.rbankSurface)
                        }
                    } header: {
                        Text(group.title)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.rbankGroupedBackground)
        .navigationTitle("Verlauf")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Beschreibung suchen")
        .refreshable {
            await appModel.refreshProfile()
        }
        .task(id: appModel.dataRevision) {
            await appModel.refreshProfile()
        }
    }
}
