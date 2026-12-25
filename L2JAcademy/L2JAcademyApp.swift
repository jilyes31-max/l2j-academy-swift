import SwiftUI

@main
struct L2JAcademyApp: App {
    @StateObject private var store = ProgressStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(store.state.lightMode ? .light : .dark)
        }
    }
}
