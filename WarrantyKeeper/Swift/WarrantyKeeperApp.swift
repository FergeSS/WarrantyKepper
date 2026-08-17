import SwiftUI

@main
struct WarrantyKeeperApp: App {
    @StateObject private var store = ItemStore()
    @StateObject private var language = LanguageStore()
    @StateObject private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            AppShell()
                .environmentObject(store)
                .environmentObject(language)
                .environmentObject(router)
                .preferredColorScheme(.light)
        }
    }
}
