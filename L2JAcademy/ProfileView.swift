import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var store: ProgressStore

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
                    todayCard
                    progressCard
                    settingsLink
                }
                .padding(20)
                .macContentWidth()
            }
            .background(Color.appBackground)
            .hiddenNavigationBar()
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

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Aujourd'hui").font(.headline)
            HStack {
                Text("Défi du jour")
                Spacer()
                Text(store.dailyDoneToday ? "Fait ✓ · \(store.dailyScoreToday ?? 0)/5" : "Pas encore · +25 XP")
                    .foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Text("Révisions dues")
                Spacer()
                Text("\(store.dueReviews.count)")
                    .foregroundStyle(.secondary).monospacedDigit()
            }
            Divider()
            HStack {
                Text("Révisions réussies")
                Spacer()
                Text("\(store.state.reviewsWon)")
                    .foregroundStyle(.secondary).monospacedDigit()
            }
        }
        .padding(16)
        .glassCard()
    }

    private var settingsLink: some View {
        NavigationLink {
            SettingsView()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "gearshape.fill").font(.title3).frame(width: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Réglages").font(.headline)
                    Text("Apparence, notifications, accessibilité")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold)).foregroundStyle(.secondary)
            }
            .padding(16)
            .glassCard(interactive: true)
        }
        .buttonStyle(.plain)
    }
}
