import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: ProgressStore
    @State private var search = ""

    private var filtered: [Subject] {
        guard !search.isEmpty else { return Content.subjects }
        return Content.subjects.filter {
            $0.nom.localizedCaseInsensitiveContains(search)
                || $0.lecons.contains { $0.titre.localizedCaseInsensitiveContains(search) }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    header
                    statsCard
                    if let next = store.nextLesson {
                        continueCard(subject: next.subject, lesson: next.lesson)
                    }
                    subjectsGrid
                }
                .padding(20)
            }
            .background(Color(.systemBackground))
            .navigationBarHidden(true)
            .searchable(text: $search, prompt: "Rechercher une matière ou une leçon")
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
