import SwiftUI

/// Page Réglages : apparence, notifications, accessibilité, remise à zéro.
struct SettingsView: View {
    @EnvironmentObject private var store: ProgressStore
    @ObservedObject private var reminders = ReminderManager.shared
    @State private var confirmReset = false
    #if os(macOS)
    @State private var showTimePicker = false
    @State private var pickedHour = 18
    @State private var pickedMinute = 0
    #endif

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("L2J ACADEMY")
                        .appFont(.caption, weight: .bold)
                        .secondaryText()
                        .tracking(1.5)
                    Text("Réglages").appFont(.largeTitle, weight: .bold)
                    Text("Apparence, notifications et accessibilité.")
                        .appFont(.subheadline).secondaryText()
                }

                appearanceCard
                notificationsCard
                dataCard
            }
            .padding(20)
        }
        .background(Color.appBackground)
        .navigationTitle("Réglages")
        .inlineNavigationTitle()
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "circle.lefthalf.filled").appFont(.title3)
                Text("Apparence").appFont(.headline)
            }
            Toggle("Mode clair", isOn: Binding(
                get: { store.state.lightMode },
                set: { store.setLightMode($0) }
            ))
            .tint(.primary)
            Text("Fond blanc au lieu du fond noir. Noir par défaut.")
                .appFont(.caption).secondaryText()
            Divider()
            Toggle("Contraste élevé", isOn: Binding(
                get: { store.state.highContrast },
                set: { store.setHighContrast($0) }
            ))
            .tint(.primary)
            Text("Texte plus gras et plus lisible partout.")
                .appFont(.caption).secondaryText()
            Divider()
            Toggle("Texte plus grand", isOn: Binding(
                get: { store.state.bigText },
                set: { store.setBigText($0) }
            ))
            .tint(.primary)
            Text("Augmente la taille du texte dans toute l'app.")
                .appFont(.caption).secondaryText()
        }
        .padding(16)
        .glassCard()
    }

    private var notificationsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "bell.badge.fill").appFont(.title3)
                Text("Notifications").appFont(.headline)
            }
            Toggle("Notifications", isOn: Binding(
                get: { reminders.enabled },
                set: { reminders.enabled = $0; store.refreshReminders() }
            ))
            .tint(.primary)
            if reminders.enabled {
                Divider()
                #if os(iOS)
                DatePicker("Rappel quotidien", selection: Binding(
                    get: { reminders.dailyTime },
                    set: { reminders.dailyTime = $0; store.refreshReminders() }
                ), displayedComponents: .hourAndMinute)
                .datePickerStyle(.compact)
                #else
                macTimeRow
                #endif
                Text("Chaque jour à cette heure, avec ta prochaine leçon.")
                    .appFont(.caption).secondaryText()
                Divider()
                Toggle("Protège ta série à 20 h 30", isOn: Binding(
                    get: { reminders.streakSaver },
                    set: { reminders.streakSaver = $0; store.refreshReminders() }
                ))
                .tint(.primary)
                Text("Le rappel du soir saute tout seul les jours où tu as déjà révisé.")
                    .appFont(.caption).secondaryText()
                Divider()
                Toggle("Échéances (contrôle, IPSSI, Parcoursup…)", isOn: Binding(
                    get: { reminders.deadlines },
                    set: { reminders.deadlines = $0; store.refreshReminders() }
                ))
                .tint(.primary)
                if reminders.authorization == .denied {
                    Text({
                        #if os(iOS)
                        "Notifications refusées : Réglages iPhone > L2J Academy > Notifications, puis autorise."
                        #else
                        "Notifications refusées : Réglages Système > Notifications > L2J Academy, puis autorise."
                        #endif
                    }())
                        .appFont(.caption).secondaryText()
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    #if os(macOS)
    /// Sur Mac, le sélecteur compact ne donne pas la grande carte à roues de l'iPhone :
    /// on la reproduit avec un popover sombre, deux roues heures/minutes,
    /// Réinitialiser (18:00) et coche bleue pour valider.
    private var macTimeRow: some View {
        HStack {
            Text("Rappel quotidien")
            Spacer()
            Button {
                let parts = Calendar.current.dateComponents([.hour, .minute], from: reminders.dailyTime)
                pickedHour = parts.hour ?? 18
                pickedMinute = parts.minute ?? 0
                showTimePicker = true
            } label: {
                Text(reminders.dailyTime, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
                    .appFont(.body, weight: .semibold)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.primary.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showTimePicker, arrowEdge: .bottom) {
                macTimePopover
            }
        }
    }

    private var macTimePopover: some View {
        VStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.14))
                    .frame(height: 48)
                    .padding(.horizontal, 18)
                HStack(spacing: 0) {
                    WheelColumn(values: Array(0...23), selection: $pickedHour)
                    WheelColumn(values: Array(0...59), selection: $pickedMinute)
                }
                .frame(height: 264)
            }
            HStack {
                Button("Réinitialiser") {
                    pickedHour = 18
                    pickedMinute = 0
                }
                .appFont(.body, weight: .semibold)
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.16), in: Capsule())
                .buttonStyle(.plain)
                Spacer()
                Button {
                    if let date = Calendar.current.date(bySettingHour: pickedHour, minute: pickedMinute, second: 0, of: Date()) {
                        reminders.dailyTime = date
                        store.refreshReminders()
                    }
                    showTimePicker = false
                } label: {
                    Image(systemName: "checkmark")
                        .appFont(.title3, weight: .bold)
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Color.blue, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
        .padding(.top, 14)
        .frame(width: 380)
        .background(Color(white: 0.13))
        .preferredColorScheme(.dark)
    }
    #endif

    private var dataCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.counterclockwise").appFont(.title3)
                Text("Données").appFont(.headline)
            }
            Text("XP, série, leçons, erreurs et défi repartent à zéro. Tes réglages restent.")
                .appFont(.caption).secondaryText()
            Button(confirmReset ? "Touche encore pour tout remettre à zéro" : "Remettre la progression à zéro") {
                if confirmReset {
                    store.reset()
                    confirmReset = false
                } else {
                    confirmReset = true
                }
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .glassCard()
    }
}

#if os(macOS)
/// Roue défilante heures/minutes façon iPhone : le style .wheel natif n'existe pas sur Mac,
/// donc colonne qui défile et s'aligne sur la valeur centrale, estompée en haut et en bas.
private struct WheelColumn: View {
    let values: [Int]
    @Binding var selection: Int
    @State private var scrolled: Int?

    private let rowHeight: CGFloat = 48
    private let visibleHeight: CGFloat = 264

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(values, id: \.self) { value in
                    Text(String(format: "%02d", value))
                        .font(.system(size: 30, weight: value == selection ? .semibold : .regular))
                        .foregroundStyle(value == selection ? Color.white : Color.white.opacity(0.45))
                        .frame(maxWidth: .infinity)
                        .frame(height: rowHeight)
                        .contentShape(Rectangle())
                        .onTapGesture { selection = value }
                        .id(value)
                }
            }
            .scrollTargetLayout()
            .padding(.vertical, (visibleHeight - rowHeight) / 2)
        }
        .frame(height: visibleHeight)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $scrolled, anchor: .center)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.25),
                    .init(color: .black, location: 0.75),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
        )
        .onAppear { scrolled = selection }
        .onChange(of: scrolled) { _, newValue in
            if let newValue { selection = newValue }
        }
        .onChange(of: selection) { _, newValue in
            if scrolled != newValue {
                withAnimation(.easeInOut(duration: 0.25)) { scrolled = newValue }
            }
        }
    }
}
#endif
