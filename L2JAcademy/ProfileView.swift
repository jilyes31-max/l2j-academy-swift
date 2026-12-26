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
                    badgesCard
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

    // MARK: - Badges

    private struct Badge: Identifiable {
        let icon: String
        let label: String
        let condition: String
        let earned: Bool
        var id: String { label }
    }

    private var badges: [Badge] {
        let state = store.state
        let startedSubjects = Content.subjects.filter { subject in
            subject.lecons.contains { state.lessonsDone.contains($0.id) }
        }.count
        let perfectQuiz = Content.subjects.contains { subject in
            subject.lecons.contains { lesson in
                !lesson.quiz.isEmpty
                    && lesson.quiz.allSatisfy { state.questionsWon.contains($0.id) }
            }
        }
        let masteredLessons = Content.subjects.reduce(0) { total, subject in
            total + subject.lecons.filter { lesson in
                state.lessonsDone.contains(lesson.id)
                    && lesson.quiz.allSatisfy { state.questionsWon.contains($0.id) }
                    && lesson.cards.allSatisfy { state.cardsKnown.contains($0.id) }
            }.count
        }
        let subjectFinished = Content.subjects.contains { subject in
            !subject.lecons.isEmpty
                && subject.lecons.allSatisfy { state.lessonsDone.contains($0.id) }
        }
        return [
            Badge(icon: "🌱", label: "Premier pas",
                  condition: "Gagner tes premiers XP", earned: state.xp > 0),
            Badge(icon: "🔥", label: "Série de 3 jours",
                  condition: "Réviser 3 jours de suite", earned: state.bestStreak >= 3),
            Badge(icon: "💯", label: "100 XP",
                  condition: "Atteindre 100 XP", earned: state.xp >= 100),
            Badge(icon: "🧭", label: "5 matières touchées",
                  condition: "Commencer 5 matières", earned: startedSubjects >= 5),
            Badge(icon: "🎯", label: "Quiz sans faute",
                  condition: "Réussir tout un quiz", earned: perfectQuiz),
            Badge(icon: "🏃", label: "10 leçons finies",
                  condition: "Finir 10 leçons", earned: state.lessonsDone.count >= 10),
            Badge(icon: "⚡", label: "Défi relevé",
                  condition: "Finir un défi du jour", earned: !state.dailyScores.isEmpty),
            Badge(icon: "👑", label: "Niveau 5",
                  condition: "Atteindre le niveau 5", earned: store.levelIndex >= 4),
            Badge(icon: "⭐", label: "5 leçons maîtrisées",
                  condition: "Maîtriser 5 leçons", earned: masteredLessons >= 5),
            Badge(icon: "🏆", label: "Matière terminée",
                  condition: "Finir toutes les leçons d'une matière", earned: subjectFinished),
            Badge(icon: "🧠", label: "25 révisions espacées",
                  condition: "Réussir 25 révisions", earned: state.reviewsWon >= 25),
            Badge(icon: "🚀", label: "500 XP",
                  condition: "Atteindre 500 XP", earned: state.xp >= 500),
        ]
    }

    private var badgesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Badges").font(.headline)
                Spacer()
                Text("\(badges.filter(\.earned).count)/\(badges.count)")
                    .font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)],
                      spacing: 12) {
                ForEach(badges) { badge in
                    VStack(spacing: 6) {
                        Text(badge.icon)
                            .font(.system(size: 34))
                            .grayscale(badge.earned ? 0 : 1)
                        Text(badge.label)
                            .font(.subheadline.weight(.semibold))
                            .multilineTextAlignment(.center)
                        Text(badge.earned ? "Gagné ✓" : badge.condition)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 112)
                    .padding(10)
                    .background(Color.primary.opacity(badge.earned ? 0.10 : 0.04),
                                in: RoundedRectangle(cornerRadius: 18))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color.primary.opacity(badge.earned ? 0.35 : 0.10),
                                    lineWidth: 1)
                    }
                    .opacity(badge.earned ? 1 : 0.55)
                }
            }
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
