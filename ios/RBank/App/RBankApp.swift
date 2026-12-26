import SwiftUI

@main
struct RBankApp: App {
    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appModel)
                .tint(.rbankAccent)
        }
    }
}
