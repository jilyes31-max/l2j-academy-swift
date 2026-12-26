import SwiftUI
#if os(macOS)
import AppKit
#endif

/// Liquid Glass natif iOS/macOS 26 (`glassEffect`) quand il est disponible,
/// sinon verre dépoli classique (`.ultraThinMaterial`).
/// Noir et blanc uniquement, aucune couleur.
/// Préférences d'accessibilité partagées dans toute l'app (Mac + iPhone).
private struct HighContrastKey: EnvironmentKey { static let defaultValue = false }
private struct BigTextKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    var highContrast: Bool {
        get { self[HighContrastKey.self] }
        set { self[HighContrastKey.self] = newValue }
    }
    var bigText: Bool {
        get { self[BigTextKey.self] }
        set { self[BigTextKey.self] = newValue }
    }
}

struct GlassCard: ViewModifier {
    var cornerRadius: CGFloat = 24
    var interactive: Bool = false
    @Environment(\.highContrast) private var highContrast

    @ViewBuilder
    func body(content: GlassCard.Content) -> some View {
        card(content)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        Color.primary.opacity(highContrast ? 0.9 : 0.18),
                        lineWidth: highContrast ? 2 : 0.5
                    )
            )
    }

    @ViewBuilder
    private func card(_ content: GlassCard.Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            if interactive {
                content.glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
            } else {
                content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
            }
        } else {
            fallback(content)
        }
        #else
        fallback(content)
        #endif
    }

    private func fallback(_ content: GlassCard.Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius))
    }
}

/// Texte secondaire : gris normal, presque blanc/noir en contraste élevé.
struct SecondaryText: ViewModifier {
    @Environment(\.highContrast) private var highContrast
    func body(content: SecondaryText.Content) -> some View {
        content.foregroundStyle(highContrast ? Color.primary.opacity(0.95) : Color.secondary)
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 24, interactive: Bool = false) -> some View {
        modifier(GlassCard(cornerRadius: cornerRadius, interactive: interactive))
    }
}

/// Petit bouton rond verre lune/soleil, en haut à droite.
struct ThemeButton: View {
    @EnvironmentObject private var store: ProgressStore

    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.35)) {
                store.setLightMode(!store.state.lightMode)
            }
        } label: {
            Image(systemName: store.state.lightMode ? "moon.fill" : "sun.max.fill")
                .font(.system(size: 17, weight: .semibold))
                .frame(width: 40, height: 40)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .glassCard(cornerRadius: 20, interactive: true)
        .accessibilityLabel(store.state.lightMode ? "Passer en mode sombre" : "Passer en mode clair")
    }
}

/// Adaptations iPhone / Mac : fond système et barres de navigation.
extension Color {
    static var appBackground: Color {
        #if os(iOS)
        Color(.systemBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }
}

extension View {
    @ViewBuilder
    func inlineNavigationTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    @ViewBuilder
    func hiddenNavigationBar() -> some View {
        #if os(iOS)
        navigationBarHidden(true)
        #else
        self
        #endif
    }

    func secondaryText() -> some View { modifier(SecondaryText()) }

    /// Applique contraste élevé + texte plus grand à toute une hiérarchie.
    func accessibilityPrefs(highContrast: Bool, bigText: Bool) -> some View {
        self
            .environment(\.highContrast, highContrast)
            .environment(\.bigText, bigText)
            .highContrastText(highContrast)
            .dynamicTypeSize(bigText ? .accessibility2 : .large)
    }

    /// Contraste élevé : `legibilityWeight` n'existe que sur iOS ;
    /// sur Mac, on épaissit le texte via le poids de police.
    @ViewBuilder
    func highContrastText(_ enabled: Bool) -> some View {
        #if os(iOS)
        legibilityWeight(enabled ? .bold : .regular)
            .fontWeight(enabled ? .semibold : .regular)
        #else
        fontWeight(enabled ? .bold : .regular)
        #endif
    }

    @ViewBuilder
    func noAutocapitalization() -> some View {
        #if os(iOS)
        textInputAutocapitalization(.never)
        #else
        self
        #endif
    }

    /// Sur Mac, le contenu reste centré et lisible au lieu de s'étirer.
    @ViewBuilder
    func macContentWidth(_ width: CGFloat = 920) -> some View {
        #if os(macOS)
        frame(maxWidth: width)
        .frame(maxWidth: .infinity)
        #else
        self
        #endif
    }
}
