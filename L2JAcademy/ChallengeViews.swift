import SwiftUI

/// Défi du jour : 5 questions de toutes les matières, +25 XP une fois par jour.
struct DailyChallengeView: View {
    @EnvironmentObject private var store: ProgressStore
    @State private var replay = false

    var body: some View {
        Group {
            if let score = store.dailyScoreToday, !replay {
                ScrollView {
                    VStack(spacing: 14) {
                        Text("Défi du jour fait ✓").font(.title2.weight(.bold))
                        Text("\(score)/5").font(.system(size: 56, weight: .bold)).monospacedDigit()
                        Text("+25 XP déjà gagnés. Nouveau défi demain.")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Refaire pour m'entraîner (sans XP)") { replay = true }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .buttonStyle(.plain)
                            .glassCard(cornerRadius: 20, interactive: true)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .glassCard()
                    .padding(20)
                }
            } else {
                QuestionRunnerView(
                    title: "Défi du jour",
                    subtitle: "5 questions · +25 XP",
                    questions: store.dailyQuestions,
                    finishLabel: "Défi terminé · +25 XP"
                ) { score in
                    store.completeDaily(score: score)
                }
            }
        }
        .background(Color(.systemBackground))
        .navigationTitle("Défi du jour")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Révisions : les questions ratées reviennent à J+1, puis J+3, puis J+7.
struct ReviewsView: View {
    @EnvironmentObject private var store: ProgressStore
    @State private var started: [QuestionContext]? = nil

    var body: some View {
        Group {
            if let started {
                QuestionRunnerView(
                    title: "Mes erreurs",
                    subtitle: "Bonne réponse : prochaine étape dans 3 ou 7 jours, ou erreur effacée. Ratée : retour demain.",
                    questions: started,
                    finishLabel: "Révisions terminées"
                ) { _ in }
            } else if store.dueReviews.isEmpty {
                ScrollView {
                    VStack(spacing: 14) {
                        Text(store.scheduledReviewsCount == 0
                             ? "Zéro erreur" : "Rien à réviser aujourd'hui")
                            .font(.title2.weight(.bold))
                        Text(emptyText)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .glassCard()
                    .padding(20)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("\(store.dueReviews.count) erreur\(store.dueReviews.count > 1 ? "s" : "") à réviser aujourd'hui")
                            .font(.title3.weight(.bold))
                        Text("Répétition espacée : J+1, puis J+3, puis J+7. Après ça, l'erreur est effacée.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        ForEach(store.dueReviews) { context in
                            HStack(spacing: 12) {
                                Text(context.subject.icone).font(.system(size: 26))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(context.lesson.titre)
                                        .font(.headline)
                                        .multilineTextAlignment(.leading)
                                    Text(context.question.question)
                                        .font(.caption).foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                    if let item = store.reviewItem(for: context.question) {
                                        Text("Étape J+\([1, 3, 7][min(item.stage, 2)]) · ratée \(item.count) fois")
                                            .font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                            }
                            .padding(16)
                            .glassCard(cornerRadius: 20)
                        }
                        Button("Commencer les révisions") { started = store.dueReviews }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .buttonStyle(.plain)
                            .glassCard(cornerRadius: 20, interactive: true)
                    }
                    .padding(20)
                }
            }
        }
        .background(Color(.systemBackground))
        .navigationTitle("Révisions")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyText: String {
        if store.scheduledReviewsCount == 0 {
            return "Rien à revoir. Les questions que tu rates dans les quiz reviendront ici demain."
        }
        if let next = store.nextReviewDay {
            return "\(store.scheduledReviewsCount) révision(s) programmée(s). Prochaine : \(next). Le cerveau consolide entre les sessions."
        }
        return "Tout est à jour."
    }
}

/// Série de questions partagée par le défi du jour et les révisions.
struct QuestionRunnerView: View {
    @EnvironmentObject private var store: ProgressStore
    let title: String
    let subtitle: String
    let questions: [QuestionContext]
    let finishLabel: String
    let onFinish: (Int) -> Void

    @State private var index = 0
    @State private var picked: String? = nil
    @State private var score = 0
    @State private var finished = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if questions.isEmpty {
                    Text("Aucune question.").foregroundStyle(.secondary)
                } else if finished {
                    resultView
                } else {
                    questionView(questions[index])
                }
            }
            .padding(20)
        }
    }

    private func questionView(_ context: QuestionContext) -> some View {
        let q = context.question
        return VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.title2.weight(.bold))
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            ProgressView(value: Double(index + (picked == nil ? 0 : 1)),
                         total: Double(questions.count))
                .tint(.primary)
            Text("\(context.subject.nom) · \(context.lesson.titre)")
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text("Question \(index + 1) sur \(questions.count)")
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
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
                    Text(picked == q.bonneReponse ? "Bonne réponse" : "Pas tout à fait, elle revient demain")
                        .font(.headline)
                    Text(q.explication).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(16)
                .glassCard(cornerRadius: 18)

                Button(index == questions.count - 1 ? "Voir le résultat" : "Continuer") {
                    picked = nil
                    if index == questions.count - 1 {
                        finished = true
                        onFinish(score)
                    } else {
                        index += 1
                    }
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
            Text("\(score)/\(questions.count)")
                .font(.system(size: 56, weight: .bold)).monospacedDigit()
            Text(score == questions.count ? "Sans faute." : finishLabel)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if store.dueReviews.count > 0 {
                Text("Il te reste \(store.dueReviews.count) révision(s) pour aujourd'hui, dans Révisions.")
                    .font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .glassCard()
    }

    private func pick(_ reponse: String, _ q: QuizQuestion) {
        picked = reponse
        let correct = reponse == q.bonneReponse
        if correct { score += 1 }
        store.answer(q, correct: correct)
    }
}
