import SwiftUI

/// Barre du bas Apprendre / Profil.
/// Sur iOS 26, la TabView native est automatiquement en Liquid Glass.
struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Apprendre", systemImage: "book.fill") }
            ProfileView()
                .tabItem { Label("Profil", systemImage: "person.crop.circle.fill") }
        }
        .tint(.primary)
    }
}
