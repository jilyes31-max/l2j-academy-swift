import SwiftUI

struct SubjectView: View {
    @EnvironmentObject private var store: ProgressStore
    let subject: Subject

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    Text(subject.icone).font(.system(size: 44))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(subject.nom).appFont(.title2, weight: .bold)
                        Text("\(Int(store.progress(of: subject) * 100)) % terminé · \(subject.lecons.count) leçons")
                            .appFont(.subheadline)
                            .secondaryText()
                    }
                    Spacer()
                }
                ProgressView(value: store.progress(of: subject))
                    .tint(.primary)

                ForEach(subject.lecons) { lesson in
                    NavigationLink {
                        LessonView(subject: subject, lesson: lesson)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: store.state.lessonsDone.contains(lesson.id)
                                  ? "checkmark.circle.fill" : "circle")
                                .appFont(.title3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lesson.titre)
                                    .appFont(.headline)
                                    .multilineTextAlignment(.leading)
                                Text("\(lesson.quiz.count) questions · \(lesson.cards.count) flashcards")
                                    .appFont(.caption)
                                    .secondaryText()
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .appFont(.footnote, weight: .bold)
                                .secondaryText()
                        }
                        .padding(16)
                        .glassCard(cornerRadius: 20, interactive: true)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .background(Color.appBackground)
        .navigationTitle(subject.nom)
        .inlineNavigationTitle()
    }
}
