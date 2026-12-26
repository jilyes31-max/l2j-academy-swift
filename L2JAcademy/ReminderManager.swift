import Foundation
import SwiftUI
import UserNotifications

/// Rappels locaux de révision : quotidien réglable, protection de série le soir
/// et échéances importantes. Aucun serveur, tout est programmé sur l'appareil (iPhone ou Mac).
@MainActor
final class ReminderManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderManager()

    @Published var enabled: Bool {
        didSet {
            defaults.set(enabled, forKey: Keys.enabled)
            if !enabled { removeScheduled() }
        }
    }
    @Published var dailyTime: Date {
        didSet {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: dailyTime)
            defaults.set(parts.hour ?? 18, forKey: Keys.hour)
            defaults.set(parts.minute ?? 0, forKey: Keys.minute)
        }
    }
    @Published var streakSaver: Bool {
        didSet { defaults.set(streakSaver, forKey: Keys.streakSaver) }
    }
    @Published var deadlines: Bool {
        didSet { defaults.set(deadlines, forKey: Keys.deadlines) }
    }
    @Published private(set) var authorization: UNAuthorizationStatus = .notDetermined

    private let defaults = UserDefaults.standard
    private let center = UNUserNotificationCenter.current()

    private enum Keys {
        static let enabled = "l2j-reminders-enabled"
        static let hour = "l2j-reminders-hour"
        static let minute = "l2j-reminders-minute"
        static let streakSaver = "l2j-reminders-streak-saver"
        static let deadlines = "l2j-reminders-deadlines"
    }

    private override init() {
        let defaults = UserDefaults.standard
        // Activés par défaut : L2J a demandé des rappels, le système demandera l'autorisation.
        enabled = defaults.object(forKey: Keys.enabled) == nil ? true : defaults.bool(forKey: Keys.enabled)
        streakSaver = defaults.object(forKey: Keys.streakSaver) == nil ? true : defaults.bool(forKey: Keys.streakSaver)
        deadlines = defaults.object(forKey: Keys.deadlines) == nil ? true : defaults.bool(forKey: Keys.deadlines)
        let hour = defaults.object(forKey: Keys.hour) == nil ? 18 : defaults.integer(forKey: Keys.hour)
        let minute = defaults.integer(forKey: Keys.minute)
        dailyTime = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        super.init()
        center.delegate = self
    }

    // MARK: - Programmation

    /// À appeler au lancement, au retour dans l'app et après une révision :
    /// reprogramme les 14 prochains jours avec l'état actuel (prochaine leçon, série).
    func refresh(nextSubject: String?, nextLesson: String?, streak: Int, revisedToday: Bool) {
        Task { await schedule(nextSubject: nextSubject, nextLesson: nextLesson,
                              streak: streak, revisedToday: revisedToday) }
    }

    private func schedule(nextSubject: String?, nextLesson: String?, streak: Int, revisedToday: Bool) async {
        try? await center.setBadgeCount(0)
        let settings = await center.notificationSettings()
        authorization = settings.authorizationStatus

        guard enabled else { removeScheduled(); return }

        if settings.authorizationStatus == .notDetermined {
            let granted = (try? await center.requestAuthorization(options: [.alert, .badge, .sound])) ?? false
            authorization = granted ? .authorized : .denied
            guard granted else { return }
        } else if settings.authorizationStatus == .denied {
            return
        }

        // On repart de zéro pour éviter les doublons et les rappels périmés.
        let pending = await center.pendingNotificationRequests()
        center.removePendingNotificationRequests(
            withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("l2j.") })

        let calendar = Calendar.current
        let now = Date()
        let timeParts = calendar.dateComponents([.hour, .minute], from: dailyTime)
        let subjects = Content.subjects

        for offset in 0..<14 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            let dayKey = Self.dayKey(day)

            // Rappel quotidien de révision à l'heure choisie.
            if let date = calendar.date(bySettingHour: timeParts.hour ?? 18,
                                        minute: timeParts.minute ?? 0, second: 0, of: day),
               date > now {
                let body: String
                if offset == 0, let nextSubject, let nextLesson {
                    body = "10 minutes : \(nextSubject) — \(nextLesson). Ta série compte sur toi."
                } else if !subjects.isEmpty {
                    let subject = subjects[(calendar.ordinality(of: .day, in: .year, for: day) ?? offset) % subjects.count]
                    body = "10 minutes de \(subject.nom) aujourd'hui, et ta série continue."
                } else {
                    body = "10 minutes de révision aujourd'hui, et ta série continue."
                }
                await add(id: "l2j.daily.\(dayKey)", title: "C'est l'heure de réviser",
                          body: body, date: date)
            }

            // Protection de série à 20 h 30, sauf si déjà révisé aujourd'hui.
            if streakSaver, !(offset == 0 && revisedToday),
               let date = calendar.date(bySettingHour: 20, minute: 30, second: 0, of: day),
               date > now {
                let body = streak > 0
                    ? "Ta série de \(streak) jour\(streak > 1 ? "s" : "") se joue ce soir : une leçon ou un quiz et c'est sauvé."
                    : "Une leçon ou un quiz ce soir, et ta série démarre."
                await add(id: "l2j.streak.\(dayKey)", title: "Protège ta série",
                          body: body, date: date)
            }
        }

        if deadlines {
            for deadline in Self.deadlines where deadline.date > now {
                await add(id: deadline.id, title: deadline.title, body: deadline.body, date: deadline.date)
            }
        }
    }

    private func add(id: String, title: String, body: String, date: Date) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.badge = 1
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private func removeScheduled() {
        Task {
            let pending = await center.pendingNotificationRequests()
            center.removePendingNotificationRequests(
                withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("l2j.") })
        }
    }

    // MARK: - Échéances connues de L2J

    private struct Deadline { let id: String; let title: String; let body: String; let date: Date }

    private static var deadlines: [Deadline] {
        func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            Calendar.current.date(from: DateComponents(
                year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
        }
        return [
            Deadline(id: "l2j.deadline.rentree", title: "Rentrée demain",
                     body: "Reprise des cours demain. Prépare tes affaires et dors tôt.",
                     date: date(2027, 1, 3, 18)),
            Deadline(id: "l2j.deadline.espagnol-veille", title: "Contrôle d'espagnol demain",
                     body: "Lettre de motivation : relis tes phrases types ce soir, surtout su / usted.",
                     date: date(2027, 1, 5, 18)),
            Deadline(id: "l2j.deadline.espagnol-jour", title: "Contrôle d'espagnol aujourd'hui",
                     body: "Tu connais tes phrases types. Respire, écris proprement, tu gères.",
                     date: date(2027, 1, 6, 7, 30)),
            Deadline(id: "l2j.deadline.ipssi", title: "IPSSI visé demain",
                     body: "Vérifie ta convocation et l'heure avant de partir à Val d'Europe.",
                     date: date(2027, 1, 15, 18)),
            Deadline(id: "l2j.deadline.parcoursup", title: "Parcoursup ouvre demain",
                     body: "Les vœux ouvrent demain : prépare ton INE, il est sur ton bulletin.",
                     date: date(2027, 1, 17, 18)),
            Deadline(id: "l2j.deadline.pix", title: "PIX ce mois-ci",
                     body: "Certification PIX en février au lycée : entraîne-toi un peu chaque semaine.",
                     date: date(2027, 2, 1, 18)),
        ]
    }

    private static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    // MARK: - Affichage quand l'app est ouverte

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }
}
