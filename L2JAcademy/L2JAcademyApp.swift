import SwiftUI

@main
struct L2JAcademyApp: App {
    @StateObject private var store = ProgressStore()
    @Environment(\.scenePhase) private var scenePhase

    private var rootView: some View {
        ContentView()
            .environmentObject(store)
            .preferredColorScheme(store.state.lightMode ? .light : .dark)
            .accessibilityPrefs(highContrast: store.state.highContrast, bigText: store.state.bigText)
            .task { store.refreshReminders() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { store.refreshReminders() }
            }
    }

    #if os(macOS)
    var body: some Scene {
        WindowGroup {
            rootView
        }
        .defaultSize(width: 1080, height: 760)
        .windowResizability(.contentMinSize)

        Settings {
            SettingsView()
                .environmentObject(store)
                .preferredColorScheme(store.state.lightMode ? .light : .dark)
                .accessibilityPrefs(highContrast: store.state.highContrast, bigText: store.state.bigText)
                .frame(width: 560, height: 640)
        }
    }
    #else
    var body: some Scene {
        WindowGroup {
            rootView
        }
    }
    #endif
}
