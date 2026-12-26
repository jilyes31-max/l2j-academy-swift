import Foundation
import SwiftUI

/// Progression de L2J : XP, série de jours, leçons terminées.
/// Sauvegardée dans UserDefaults, zéro au départ.
@MainActor
final class ProgressStore: ObservableObject {
    /// Erreur à réviser : étape 0 = J+1, étape 1 = J+3, étape 2 = J+7.
    struct ReviewItem: Codable, Equatable {
        var stage = 0
        var dueDay: String
        var count = 1
    }

    struct State: Codable {
        var xp = 0
        var streak = 0
        var bestStreak = 0
        var lastDay: String? = nil
        var lessonsDone: Set<String> = []
        var questionsWon: Set<String> = []
        var cardsKnown: Set<String> = []
        var lightMode = false
        var highContrast = false
        var bigText = false
        var reviews: [String: ReviewItem] = [:]
        var dailyScores: [String: Int] = [:]
        var reviewsWon = 0

        enum CodingKeys: String, CodingKey {
            case xp, streak, bestStreak, lastDay, lessonsDone, questionsWon
            case cardsKnown, lightMode, highContrast, bigText, reviews
            case dailyScores, reviewsWon
        }

        init() {}

        // Migration douce : les anciennes sauvegardes n'ont pas les nouveaux champs.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
            streak = try c.decodeIfPresent(Int.self, forKey: .streak) ?? 0
            bestStreak = try c.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 0
            lastDay = try c.decodeIfPresent(String.self, forKey: .lastDay)
            lessonsDone = try c.decodeIfPresent(Set<String>.self, forKey: .lessonsDone) ?? []
            questionsWon = try c.decodeIfPresent(Set<String>.self, forKey: .questionsWon) ?? []
            cardsKnown = try c.decodeIfPresent(Set<String>.self, forKey: .cardsKnown) ?? []
            lightMode = try c.decodeIfPresent(Bool.self, forKey: .lightMode) ?? false
            highContrast = try c.decodeIfPresent(Bool.self, forKey: .highContrast) ?? false
            bigText = try c.decodeIfPresent(Bool.self, forKey: .bigText) ?? false
            reviews = try c.decodeIfPresent([String: ReviewItem].self, forKey: .reviews) ?? [:]
            dailyScores = try c.decodeIfPresent([String: Int].self, forKey: .dailyScores) ?? [:]
            reviewsWon = try c.decodeIfPresent(Int.self, forKey: .reviewsWon) ?? 0
        }
    }

    @Published private(set) var state = State() {
        didSet { save() }
    }

    static let levels: [(xp: Int, nom: String)] = [
        (0, "Curieux"), (100, "Apprenti"), (250, "Motivé"), (500, "Régulier"),
        (900, "Solide"), (1400, "Confirmé"), (2000, "Expert"),
        (2800, "Redoutable"), (3800, "Maître"), (5000, "Légende du Bac")
    ]

    private let key = "l2j-academy-swift-progress"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(State.self, from: data) {
            state = decoded
        }
        // Série cassée si le dernier jour actif n'est ni aujourd'hui ni hier.
        if let last = state.lastDay, last != Self.dayKey(), last != Self.dayKey(offset: -1) {
            state.streak = 0
        }
    }

    // MARK: - Niveau

    var levelIndex: Int {
        Self.levels.lastIndex(where: { state.xp >= $0.xp }) ?? 0
    }
    var levelName: String { Self.levels[levelIndex].nom }
    var nextLevel: (xp: Int, nom: String)? {
        levelIndex + 1 < Self.levels.count ? Self.levels[levelIndex + 1] : nil
    }
    var levelProgress: Double {
        guard let next = nextLevel else { return 1 }
        let start = Self.levels[levelIndex].xp
        return Double(state.xp - start) / Double(next.xp - start)
    }

    // MARK: - Gains

    /// +20 XP la première fois qu'une leçon est lue.
    func lessonRead(_ lesson: Lesson) {
        touchDay()
        guard !state.lessonsDone.contains(lesson.id) else { return }
        state.lessonsDone.insert(lesson.id)
        state.xp += 20
    }

    /// +10 XP la première fois qu'une question est réussie.
    func questionWon(_ question: QuizQuestion) {
        answer(question, correct: true)
    }

    /// Réponse à une question, partout dans l'app.
    /// Bonne : +10 XP la première fois, et l'erreur avance J+1 → J+3 → J+7 → effacée.
    /// Fausse : l'erreur revient demain (J+1), étape remise à zéro.
    func answer(_ question: QuizQuestion, correct: Bool) {
        touchDay()
        if correct {
            if !state.questionsWon.contains(question.id) {
                state.questionsWon.insert(question.id)
                state.xp += 10
            }
            if let item = state.reviews[question.id] {
                state.reviewsWon += 1
                switch item.stage {
                case 0:
                    state.reviews[question.id] = ReviewItem(
                        stage: 1, dueDay: Self.dayKey(offset: 3), count: item.count)
                case 1:
                    state.reviews[question.id] = ReviewItem(
                        stage: 2, dueDay: Self.dayKey(offset: 7), count: item.count)
                default:
                    state.reviews.removeValue(forKey: question.id)
                }
            }
        } else {
            let count = (state.reviews[question.id]?.count ?? 0) + 1
            state.reviews[question.id] = ReviewItem(
                stage: 0, dueDay: Self.dayKey(offset: 1), count: count)
        }
    }

    func setCardKnown(_ card: Flashcard, known: Bool) {
        touchDay()
        if known { state.cardsKnown.insert(card.id) } else { state.cardsKnown.remove(card.id) }
    }

    func setLightMode(_ light: Bool) { state.lightMode = light }
    func setHighContrast(_ on: Bool) { state.highContrast = on }
    func setBigText(_ on: Bool) { state.bigText = on }

    // MARK: - Défi du jour

    /// 5 questions tirées de toutes les matières, mêmes questions toute la journée.
    var dailyQuestions: [QuestionContext] {
        let seed = Self.dayKey().utf8.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1) }
        var rng = StableRNG(seed: seed)
        return Array(Content.allQuestions.shuffled(using: &rng).prefix(5))
    }

    var dailyScoreToday: Int? { state.dailyScores[Self.dayKey()] }
    var dailyDoneToday: Bool { dailyScoreToday != nil }

    /// +25 XP une seule fois par jour, à la fin du défi.
    func completeDaily(score: Int) {
        touchDay()
        guard state.dailyScores[Self.dayKey()] == nil else { return }
        state.dailyScores[Self.dayKey()] = score
        state.xp += 25
    }

    // MARK: - Révisions (répétition espacée)

    /// Erreurs dues aujourd'hui ou avant, les plus anciennes d'abord.
    var dueReviews: [QuestionContext] {
        let today = Self.dayKey()
        return state.reviews
            .filter { $0.value.dueDay <= today }
            .sorted { $0.value.dueDay < $1.value.dueDay }
            .compactMap { Content.questionContext(id: $0.key) }
    }

    var scheduledReviewsCount: Int { state.reviews.count }

    /// Prochaine date de révision programmée, si rien n'est dû aujourd'hui.
    var nextReviewDay: String? {
        let today = Self.dayKey()
        return state.reviews.values.map(\.dueDay).filter { $0 > today }.min()
    }

    func reviewItem(for question: QuizQuestion) -> ReviewItem? {
        state.reviews[question.id]
    }

    /// Vrai si L2J a déjà révisé aujourd'hui (série du jour validée).
    var revisedToday: Bool { state.lastDay == Self.dayKey() }

    /// Reprogramme les rappels avec la prochaine leçon et la série actuelles.
    func refreshReminders() {
        ReminderManager.shared.refresh(
            nextSubject: nextLesson?.subject.nom,
            nextLesson: nextLesson?.lesson.titre,
            streak: state.streak,
            revisedToday: revisedToday)
    }

    func reset() {
        // La progression repart à zéro, les réglages d'apparence restent.
        let light = state.lightMode
        let contrast = state.highContrast
        let bigText = state.bigText
        state = State()
        state.lightMode = light
        state.highContrast = contrast
        state.bigText = bigText
        refreshReminders()
    }

    // MARK: - Progression par matière

    func progress(of subject: Subject) -> Double {
        guard !subject.lecons.isEmpty else { return 0 }
        let done = subject.lecons.filter { state.lessonsDone.contains($0.id) }.count
        return Double(done) / Double(subject.lecons.count)
    }

    /// Première leçon pas encore terminée, pour « Continuer à apprendre ».
    var nextLesson: (subject: Subject, lesson: Lesson)? {
        for subject in Content.subjects {
            for lesson in subject.lecons where !state.lessonsDone.contains(lesson.id) {
                return (subject, lesson)
            }
        }
        return nil
    }

    // MARK: - Interne

    private func touchDay() {
        let today = Self.dayKey()
        guard state.lastDay != today else { return }
        state.streak = (state.lastDay == Self.dayKey(offset: -1)) ? state.streak + 1 : 1
        state.bestStreak = max(state.bestStreak, state.streak)
        state.lastDay = today
        // Révision du jour faite : le rappel « protège ta série » de ce soir saute.
        refreshReminders()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private static func dayKey(offset: Int = 0) -> String {
        let date = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
