import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: ProgressStore
    @State private var search = ""

    private var query: String {
        search.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filtered: [Subject] {
        guard !query.isEmpty else { return Content.subjects }
        return Content.subjects.filter { $0.nom.localizedCaseInsensitiveContains(query) }
    }

    /// Leçons qui correspondent à la recherche (titre, matière ou contenu).
    private var lessonResults: [(subject: Subject, lesson: Lesson)] {
        guard !query.isEmpty else { return [] }
        return Content.subjects.flatMap { subject in
            subject.lecons
                .filter {
                    $0.titre.localizedCaseInsensitiveContains(query)
                        || subject.nom.localizedCaseInsensitiveContains(query)
                        || $0.points.contains { $0.localizedCaseInsensitiveContains(query) }
                }
                .map { (subject: subject, lesson: $0) }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    statsCard
                    searchField
                    if query.isEmpty {
                        todayCard
                        if let next = store.nextLesson {
                            continueCard(subject: next.subject, lesson: next.lesson)
                        }
                        subjectsGrid
                    } else {
                        searchResults
                    }
                }
                .padding(20)
                .macContentWidth()
            }
            .background(Color.appBackground)
            .hiddenNavigationBar()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("L2J ACADEMY")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .tracking(1.5)
                Text("Bonjour L2J")
                    .font(.largeTitle.weight(.bold))
                Text("Réussir la Terminale Bac Pro")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            ThemeButton()
        }
    }

    private var statsCard: some View {
        HStack(spacing: 0) {
            stat(value: "\(store.state.streak)", label: "jours de série", icon: "flame.fill")
            Divider().frame(height: 40)
            stat(value: "\(store.state.xp)", label: "XP · Niv. \(store.levelIndex + 1) \(store.levelName)", icon: "bolt.fill")
        }
        .padding(.vertical, 16)
        .glassCard()
    }

    private func stat(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(value).font(.title2.weight(.bold)).monospacedDigit()
            }
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func continueCard(subject: Subject, lesson: Lesson) -> some View {
        NavigationLink {
            LessonView(subject: subject, lesson: lesson)
        } label: {
            HStack(spacing: 14) {
                Text(subject.icone).font(.system(size: 34))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Continuer à apprendre")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(lesson.titre)
                        .font(.headline)
                        .multilineTextAlignment(.leading)
                    Text(subject.nom)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .glassCard(interactive: true)
        }
        .buttonStyle(.plain)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Rechercher une matière ou une leçon", text: $search)
                .noAutocapitalization()
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Effacer la recherche")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .glassCard(cornerRadius: 999)
    }

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Aujourd'hui").font(.title3.weight(.bold))
            NavigationLink {
                DailyChallengeView()
            } label: {
                todayRow(icon: "bolt.fill", title: "Défi du jour",
                         subtitle: store.dailyDoneToday
                            ? "Fait aujourd'hui ✓ · \(store.dailyScoreToday ?? 0)/5"
                            : "5 questions · +25 XP")
            }
            .buttonStyle(.plain)
            NavigationLink {
                ReviewsView()
            } label: {
                todayRow(icon: "brain.head.profile", title: "Révisions du jour",
                         subtitle: reviewsSubtitle)
            }
            .buttonStyle(.plain)
        }
    }

    private var reviewsSubtitle: String {
        let due = store.dueReviews.count
        if due > 0 { return "\(due) erreur\(due > 1 ? "s" : "") à réviser aujourd'hui (J+1/J+3/J+7)" }
        if let next = store.nextReviewDay { return "Rien aujourd'hui · prochaine le \(next)" }
        return "Aucune erreur, propre"
    }

    private func todayRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3).frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).multilineTextAlignment(.leading)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold)).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard(interactive: true)
    }

    private var searchResults: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Résultats").font(.title3.weight(.bold))
                Spacer()
                Text("\(filtered.count + lessonResults.count) résultat\(filtered.count + lessonResults.count > 1 ? "s" : "")")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if filtered.isEmpty && lessonResults.isEmpty {
                Text("Rien trouvé. Essaie un autre mot.")
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
            }
            ForEach(filtered) { subject in
                NavigationLink {
                    SubjectView(subject: subject)
                } label: {
                    resultRow(icon: subject.icone, title: subject.nom,
                              subtitle: "Matière · \(subject.lecons.count) leçons · \(Int(store.progress(of: subject) * 100)) %")
                }
                .buttonStyle(.plain)
            }
            ForEach(lessonResults, id: \.lesson.id) { result in
                NavigationLink {
                    LessonView(subject: result.subject, lesson: result.lesson)
                } label: {
                    resultRow(icon: result.subject.icone, title: result.lesson.titre,
                              subtitle: "Leçon · \(result.subject.nom) · \(result.lesson.quiz.count) questions · \(result.lesson.cards.count) flashcards")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func resultRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            Text(icon).font(.system(size: 30))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).multilineTextAlignment(.leading)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold)).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard(cornerRadius: 20, interactive: true)
    }

    private var subjectsGrid: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Mes matières").font(.title3.weight(.bold))
                Spacer()
                Text("\(Content.subjects.count) matières")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14),
                                GridItem(.flexible(), spacing: 14),
                                GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(filtered) { subject in
                    NavigationLink {
                        SubjectView(subject: subject)
                    } label: {
                        VStack(spacing: 8) {
                            Text(subject.icone).font(.system(size: 38))
                            Text(subject.nom)
                                .font(.footnote.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                            Text("\(Int(store.progress(of: subject) * 100)) %")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        .frame(maxWidth: .infinity, minHeight: 118)
                        .padding(.vertical, 12)
                        .glassCard(cornerRadius: 22, interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
