import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        Group {
            switch appModel.phase {
            case .loading:
                LaunchView()
            case .signedOut:
                LoginView()
            case .pinSetup:
                PinSetupView()
            case .signedIn:
                MainTabView()
            }
        }
        .background(Color.rbankGroupedBackground.ignoresSafeArea())
        .task {
            await appModel.restoreSession()
        }
    }
}

struct MainTabView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        @Bindable var appModel = appModel

        TabView(selection: $appModel.selectedTab) {
            NavigationStack {
                DashboardView()
            }
            .tabItem {
                Label("Übersicht", systemImage: "house")
            }
            .tag(AppTab.overview)

            NavigationStack {
                TransferView()
            }
            .tabItem {
                Label("Überweisen", systemImage: "arrow.left.arrow.right")
            }
            .tag(AppTab.pay)

            NavigationStack {
                PaymentHubView()
            }
            .tabItem {
                Label("Zahlen", systemImage: "qrcode.viewfinder")
            }
            .tag(AppTab.scan)

            NavigationStack {
                TransactionsView()
            }
            .tabItem {
                Label("Verlauf", systemImage: "list.bullet.rectangle")
            }
            .tag(AppTab.activity)

            NavigationStack {
                MoreView()
            }
            .tabItem {
                Label("Mehr", systemImage: "square.grid.2x2")
            }
            .tag(AppTab.more)
        }
    }
}
