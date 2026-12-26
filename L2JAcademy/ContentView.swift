import SwiftUI

/// Apprendre / Profil : barre du bas sur iPhone, onglets natifs sur Mac.
/// Sur iOS/macOS 26, la TabView native est automatiquement en Liquid Glass.
struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Apprendre", systemImage: "book.fill") }
            ProfileView()
                .tabItem { Label("Profil", systemImage: "person.crop.circle.fill") }
        }
        .tint(.primary)
        #if os(macOS)
        .frame(minWidth: 900, minHeight: 640)
        #endif
    }
}
