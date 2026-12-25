import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: ProgressStore
    @ObservedObject private var reminders = ReminderManager.shared
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("L2J ACADEMY")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .tracking(1.5)
                            Text("Profil").font(.largeTitle.weight(.bold))
                        }
                        Spacer()
                        ThemeButton()
                    }

                    statsCard
                    levelCard
                    progressCard
                    remindersCard
                    settingsCard
                }
                .padding(20)
            }
            .background(Color(.systemBackground))
            .navigationBarHidden(true)
        }
    }

    private var statsCard: some View {
        HStack(spacing: 0) {
            stat("\(store.state.streak)", "jours de série")
            Divider().frame(height: 40)
            stat("\(store.state.xp)", "XP total")
            Divider().frame(height: 40)
            stat("\(store.state.lessonsDone.count)/\(Content.totalLessons)", "leçons finies")
        }
        .padding(.vertical, 16)
        .glassCard()
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.weight(.bold)).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var levelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Niveau \(store.levelIndex + 1) · \(store.levelName)")
                    .font(.headline)
                Spacer()
                Text("\(store.state.xp) XP")
                    .font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
            }
            ProgressView(value: store.levelProgress).tint(.primary)
            if let next = store.nextLevel {
                Text("\(next.xp - store.state.xp) XP avant le niveau \(store.levelIndex + 2) · \(next.nom)")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Niveau maximum.").font(.caption).foregroundStyle(.secondary)
            }
            Text("Meilleure série : \(store.state.bestStreak) jours · Questions réussies : \(store.state.questionsWon.count)")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard()
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Progression par matière").font(.headline)
            ForEach(Content.subjects) { subject in
                HStack(spacing: 12) {
                    Text(subject.icone).font(.system(size: 24))
                    VStack(alignment: .leading, spacing: 4) {
                        Text(subject.nom).font(.subheadline.weight(.semibold))
                        ProgressView(value: store.progress(of: subject)).tint(.primary)
                    }
                    Text("\(Int(store.progress(of: subject) * 100)) %")
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private var remindersCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "bell.badge.fill").font(.title3)
                Text("Rappels de révision").font(.headline)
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
                Divider()
                Toggle("Protège ta série à 20 h 30", isOn: Binding(
                    get: { reminders.streakSaver },
                    set: { reminders.streakSaver = $0; store.refreshReminders() }
                ))
                .tint(.primary)
                Divider()
                Toggle("Échéances (contrôle, IPSSI, Parcoursup…)", isOn: Binding(
                    get: { reminders.deadlines },
                    set: { reminders.deadlines = $0; store.refreshReminders() }
                ))
                .tint(.primary)
                if reminders.authorization == .denied {
                    Text("Notifications refusées : Réglages iPhone > L2J Academy > Notifications, puis autorise.")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("Le rappel du soir saute tout seul les jours où tu as déjà révisé.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private var settingsCard: some View {
        VStack(spacing: 14) {
            Toggle("Mode clair", isOn: Binding(
                get: { store.state.lightMode },
                set: { store.setLightMode($0) }
            ))
            .tint(.primary)
            Divider()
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
