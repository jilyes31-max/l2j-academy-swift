import SwiftUI

@main
struct L2JAcademyApp: App {
    @StateObject private var store = ProgressStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(store.state.lightMode ? .light : .dark)
                .legibilityWeight(store.state.highContrast ? .bold : .regular)
                .dynamicTypeSize(store.state.bigText ? .accessibility1 : .large)
                .task { store.refreshReminders() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.refreshReminders() }
                }
        }
        #if os(macOS)
        .defaultSize(width: 1080, height: 760)
        .windowResizability(.contentMinSize)

        Settings {
            SettingsView()
                .environmentObject(store)
                .preferredColorScheme(store.state.lightMode ? .light : .dark)
                .frame(width: 560, height: 640)
        }
        #endif
    }
}
