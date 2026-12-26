import Foundation

struct Subject: Codable, Identifiable, Hashable {
    let id: String
    let nom: String
    let icone: String
    let lecons: [Lesson]
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let titre: String
    let points: [String]
    let cards: [Flashcard]
    let quiz: [QuizQuestion]
}

struct Flashcard: Codable, Identifiable, Hashable {
    let id: String
    let recto: String
    let verso: String
}

struct QuizQuestion: Codable, Identifiable, Hashable {
    let id: String
    let question: String
    let bonneReponse: String
    let mauvaisesReponses: [String]
    let explication: String

    /// Réponses mélangées de façon stable (même ordre à chaque affichage).
    var reponsesMelangees: [String] {
        let seed = id.utf8.reduce(UInt64(42)) { $0 &* 31 &+ UInt64($1) }
        var rng = StableRNG(seed: seed)
        return ([bonneReponse] + mauvaisesReponses).shuffled(using: &rng)
    }
}

/// Générateur pseudo-aléatoire déterministe, pour un mélange stable.
struct StableRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

/// Question replacée dans sa matière et sa leçon, pour le défi et les révisions.
struct QuestionContext: Identifiable, Hashable {
    let subject: Subject
    let lesson: Lesson
    let question: QuizQuestion
    var id: String { question.id }
}

enum Content {
    static let subjects: [Subject] = load()

    static var allQuestions: [QuestionContext] {
        subjects.flatMap { subject in
            subject.lecons.flatMap { lesson in
                lesson.quiz.map { QuestionContext(subject: subject, lesson: lesson, question: $0) }
            }
        }
    }

    static func questionContext(id: String) -> QuestionContext? {
        allQuestions.first { $0.question.id == id }
    }

    private static func load() -> [Subject] {
        guard let url = Bundle.main.url(forResource: "data", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Subject].self, from: data) else {
            return []
        }
        return decoded
    }

    static var totalLessons: Int { subjects.reduce(0) { $0 + $1.lecons.count } }
}
