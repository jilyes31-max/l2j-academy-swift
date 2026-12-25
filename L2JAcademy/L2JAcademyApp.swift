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
                .task { store.refreshReminders() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { store.refreshReminders() }
                }
        }
    }
}
