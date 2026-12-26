import SwiftUI

/// Page Réglages : apparence, notifications, accessibilité, remise à zéro.
struct SettingsView: View {
    @EnvironmentObject private var store: ProgressStore
    @ObservedObject private var reminders = ReminderManager.shared
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("L2J ACADEMY")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .tracking(1.5)
                    Text("Réglages").font(.largeTitle.weight(.bold))
                    Text("Apparence, notifications et accessibilité.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }

                appearanceCard
                notificationsCard
                dataCard
            }
            .padding(20)
        }
        .background(Color.appBackground)
        .navigationTitle("Réglages")
        .inlineNavigationTitle()
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "circle.lefthalf.filled").font(.title3)
                Text("Apparence").font(.headline)
            }
            Toggle("Mode clair", isOn: Binding(
                get: { store.state.lightMode },
                set: { store.setLightMode($0) }
            ))
            .tint(.primary)
            Text("Fond blanc au lieu du fond noir. Noir par défaut.")
                .font(.caption).foregroundStyle(.secondary)
            Divider()
            Toggle("Contraste élevé", isOn: Binding(
                get: { store.state.highContrast },
                set: { store.setHighContrast($0) }
            ))
            .tint(.primary)
            Text("Texte plus gras et plus lisible partout.")
                .font(.caption).foregroundStyle(.secondary)
            Divider()
            Toggle("Texte plus grand", isOn: Binding(
                get: { store.state.bigText },
                set: { store.setBigText($0) }
            ))
            .tint(.primary)
            Text("Augmente la taille du texte dans toute l'app.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard()
    }

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "bell.badge.fill").font(.title3)
                Text("Notifications").font(.headline)
            }
            Toggle("Notifications", isOn: Binding(
                get: { reminders.enabled },
                set: { reminders.enabled = $0; store.refreshReminders() }
            ))
            .tint(.primary)
            if reminders.enabled {
                Divider()
                DatePicker("Rappel quotidien", selection: Binding(
                    get: { reminders.dailyTime },
                    set: { reminders.dailyTime = $0; store.refreshReminders() }
                ), displayedComponents: .hourAndMinute)
                .reminderTimePickerStyle()
                Text("Chaque jour à cette heure, avec ta prochaine leçon.")
                    .font(.caption).foregroundStyle(.secondary)
                Divider()
                Toggle("Protège ta série à 20 h 30", isOn: Binding(
                    get: { reminders.streakSaver },
                    set: { reminders.streakSaver = $0; store.refreshReminders() }
                ))
                .tint(.primary)
                Text("Le rappel du soir saute tout seul les jours où tu as déjà révisé.")
                    .font(.caption).foregroundStyle(.secondary)
                Divider()
                Toggle("Échéances (contrôle, IPSSI, Parcoursup…)", isOn: Binding(
                    get: { reminders.deadlines },
                    set: { reminders.deadlines = $0; store.refreshReminders() }
                ))
                .tint(.primary)
                if reminders.authorization == .denied {
                    Text({
                        #if os(iOS)
                        "Notifications refusées : Réglages iPhone > L2J Academy > Notifications, puis autorise."
                        #else
                        "Notifications refusées : Réglages Système > Notifications > L2J Academy, puis autorise."
                        #endif
                    }())
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private var dataCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.counterclockwise").font(.title3)
                Text("Données").font(.headline)
            }
            Text("XP, série, leçons, erreurs et défi repartent à zéro. Tes réglages restent.")
                .font(.caption).foregroundStyle(.secondary)
            Button(confirmReset ? "Touche encore pour tout remettre à zéro" : "Remettre la progression à zéro") {
                if confirmReset {
                    store.reset()
                    confirmReset = false
                } else {
                    confirmReset = true
                }
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .glassCard()
    }
}

private extension View {
    /// Roue heures/minutes Apple sur iPhone, sélecteur graphique Apple sur Mac.
    @ViewBuilder
    func reminderTimePickerStyle() -> some View {
        #if os(iOS)
        self.datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)
        #else
        self.datePickerStyle(.graphical)
            .frame(maxWidth: .infinity, alignment: .leading)
        #endif
    }
}
