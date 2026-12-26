import SwiftUI

struct LessonView: View {
    let subject: Subject
    let lesson: Lesson
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 16) {
            Picker("Mode", selection: $tab) {
                Text("Leçon").tag(0)
                Text("Quiz").tag(1)
                Text("Flashcards").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)

            Group {
                switch tab {
                case 1: QuizView(lesson: lesson)
                case 2: FlashcardsView(lesson: lesson)
                default: LessonPointsView(lesson: lesson) { tab = 1 }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.top, 8)
        .background(Color(.systemBackground))
        .navigationTitle(lesson.titre)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LessonPointsView: View {
    @EnvironmentObject private var store: ProgressStore
    let lesson: Lesson
    let goQuiz: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(lesson.titre).font(.title2.weight(.bold))
                ForEach(lesson.points, id: \.self) { point in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 6))
                            .padding(.top, 7)
                        Text(point).font(.body)
                        Spacer(minLength: 0)
                    }
                    .padding(16)
                    .glassCard(cornerRadius: 18)
                }
                Button {
                    store.lessonRead(lesson)
                    goQuiz()
                } label: {
                    Text(store.state.lessonsDone.contains(lesson.id)
                         ? "Passer au quiz" : "J'ai compris, passer au quiz · +20 XP")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.plain)
                .glassCard(cornerRadius: 20, interactive: true)
            }
            .padding(20)
        }
    }
}

struct QuizView: View {
    @EnvironmentObject private var store: ProgressStore
    let lesson: Lesson
    @State private var index = 0
    @State private var picked: String? = nil
    @State private var score = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if index < lesson.quiz.count {
                    questionView(lesson.quiz[index])
                } else {
                    resultView
                }
            }
            .padding(20)
        }
    }

    private func questionView(_ q: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ProgressView(value: Double(index + (picked == nil ? 0 : 1)),
                         total: Double(lesson.quiz.count))
                .tint(.primary)
            Text("Question \(index + 1) sur \(lesson.quiz.count)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(q.question).font(.title3.weight(.bold))

            ForEach(q.reponsesMelangees, id: \.self) { reponse in
                Button { pick(reponse, q) } label: {
                    HStack {
                        Text(reponse).multilineTextAlignment(.leading)
                        Spacer()
                        if let picked {
                            if reponse == q.bonneReponse {
                                Image(systemName: "checkmark.circle.fill")
                            } else if reponse == picked {
                                Image(systemName: "xmark.circle.fill")
                            }
                        }
                    }
                    .padding(16)
                    .glassCard(cornerRadius: 18, interactive: picked == nil)
                    .opacity(picked == nil || reponse == q.bonneReponse || reponse == picked ? 1 : 0.45)
                }
                .buttonStyle(.plain)
                .disabled(picked != nil)
            }

            if picked != nil {
                VStack(alignment: .leading, spacing: 6) {
                    Text(picked == q.bonneReponse ? "Bonne réponse · +10 XP" : "Pas tout à fait, elle revient demain en révision")
                        .font(.headline)
                    Text(q.explication).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(16)
                .glassCard(cornerRadius: 18)

                Button(index == lesson.quiz.count - 1 ? "Voir le résultat" : "Continuer") {
                    picked = nil
                    index += 1
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .buttonStyle(.plain)
                .glassCard(cornerRadius: 20, interactive: true)
            }
        }
    }

    private var resultView: some View {
        VStack(spacing: 14) {
            Text("\(score)/\(lesson.quiz.count)")
                .font(.system(size: 56, weight: .bold))
                .monospacedDigit()
            Text(score == lesson.quiz.count ? "Sans faute." : "Revois la leçon et réessaie.")
                .foregroundStyle(.secondary)
            Button("Recommencer le quiz") {
                index = 0; score = 0; picked = nil
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .buttonStyle(.plain)
            .glassCard(cornerRadius: 20, interactive: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .glassCard()
    }

    private func pick(_ reponse: String, _ q: QuizQuestion) {
        picked = reponse
        let correct = reponse == q.bonneReponse
        if correct { score += 1 }
        // Ratée : la question part en révision espacée (J+1, J+3, J+7).
        store.answer(q, correct: correct)
    }
}

struct FlashcardsView: View {
    @EnvironmentObject private var store: ProgressStore
    let lesson: Lesson
    @State private var index = 0
    @State private var flipped = false

    var body: some View {
        VStack(spacing: 18) {
            if lesson.cards.isEmpty {
                Text("Aucune flashcard.").foregroundStyle(.secondary)
            } else {
                let card = lesson.cards[index]
                Text("Carte \(index + 1) sur \(lesson.cards.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Button {
                    withAnimation(.spring(duration: 0.45)) { flipped.toggle() }
                } label: {
                    VStack(spacing: 12) {
                        Text(flipped ? "RÉPONSE" : "QUESTION")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(1.5)
                        Text(flipped ? card.verso : card.recto)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)
                        Text(flipped ? "Touche pour revenir" : "Touche pour voir la réponse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 240)
                    .padding(24)
                    .glassCard(cornerRadius: 28, interactive: true)
                    .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                    .scaleEffect(x: flipped ? -1 : 1, y: 1)
                }
                .buttonStyle(.plain)

                HStack(spacing: 12) {
                    Button("À revoir") { mark(card, known: false) }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .buttonStyle(.plain)
                        .glassCard(cornerRadius: 18, interactive: true)
                    Button(store.state.cardsKnown.contains(card.id) ? "Je sais ✓" : "Je sais") {
                        mark(card, known: true)
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .buttonStyle(.plain)
                    .glassCard(cornerRadius: 18, interactive: true)
                }
            }
            Spacer()
        }
        .padding(20)
    }

    private func mark(_ card: Flashcard, known: Bool) {
        store.setCardKnown(card, known: known)
        flipped = false
        index = (index + 1) % max(lesson.cards.count, 1)
    }
}
