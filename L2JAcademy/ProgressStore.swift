import Foundation
import SwiftUI

/// Progression de L2J : XP, série de jours, leçons terminées.
/// Sauvegardée dans UserDefaults, zéro au départ.
@MainActor
final class ProgressStore: ObservableObject {
    struct State: Codable {
        var xp = 0
        var streak = 0
        var bestStreak = 0
        var lastDay: String? = nil
        var lessonsDone: Set<String> = []
        var questionsWon: Set<String> = []
        var cardsKnown: Set<String> = []
        var lightMode = false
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
        touchDay()
        guard !state.questionsWon.contains(question.id) else { return }
        state.questionsWon.insert(question.id)
        state.xp += 10
    }

    func setCardKnown(_ card: Flashcard, known: Bool) {
        touchDay()
        if known { state.cardsKnown.insert(card.id) } else { state.cardsKnown.remove(card.id) }
    }

    func setLightMode(_ light: Bool) { state.lightMode = light }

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
        let light = state.lightMode
        state = State()
        state.lightMode = light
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
