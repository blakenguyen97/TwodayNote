import AppKit
import Observation
@preconcurrency import UserNotifications
import TwodayNoteKit

/// Turns the blocks' reminders into macOS notifications. After every
/// save it compares what should be scheduled (Reminders.alerts) with what
/// is, and adds or removes the difference. Tests and snapshots (APP_STORE)
/// never schedule anything.
///
/// Clicking a notification opens the popover on the block's tab. A task's
/// notification has Đánh dấu xong; the due one also has Nhắc lại sau 10 phút.
@Observable
final class ReminderCenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderCenter()

    /// What macOS allows: Settings shows a way to fix it when it is off.
    private(set) var status: UNAuthorizationStatus = .notDetermined

    /// Real notifications only from the installed app with the real notes.
    static var isActive: Bool { !Store.isOverridden && Bundle.main.bundleIdentifier != nil }

    @ObservationIgnored private var center: UNUserNotificationCenter? {
        Self.isActive ? UNUserNotificationCenter.current() : nil
    }

    /// At launch, before a notification that opened the app arrives.
    func start() {
        guard let center else { return }
        center.delegate = self
        center.setNotificationCategories(Self.categories)
        Task { await refreshStatus() }
    }

    func refreshStatus() async {
        guard let center else { return }
        status = await center.notificationSettings().authorizationStatus
    }

    /// Asks once, when the first reminder is set or Settings turns them on.
    func requestPermission() async {
        guard let center else { return }
        if status == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        }
        await refreshStatus()
    }

    /// System Settings > Notifications > TwodayNote.
    func openSystemSettings() {
        let id = Bundle.main.bundleIdentifier ?? ""
        let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(id)")
            ?? URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!
        NSWorkspace.shared.open(url)
    }

    // MARK: Scheduling

    @ObservationIgnored private var syncing: Task<Void, Never>?

    /// Schedules what `book` asks for and removes what it no longer does.
    func sync(_ book: Notebook) {
        guard let center else { return }
        let wanted = Prefs.remindersOn
            ? Reminders.alerts(for: book.entries, soundKey: Prefs.reminderSound.rawValue) : []
        let sound = Prefs.reminderSound.notificationSound
        let previous = syncing
        syncing = Task {
            // One sync at a time, so two quick saves do not add twice.
            await previous?.value
            let pending = await center.pendingNotificationRequests().map(\.identifier)
                .filter { $0.hasPrefix(Reminders.idPrefix) }
            let wantedIDs = Set(wanted.map(\.id))
            let stale = pending.filter { !wantedIDs.contains($0) }
            if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }
            let have = Set(pending)
            for alert in wanted where !have.contains(alert.id) {
                try? await center.add(Self.request(alert, sound: sound))
            }
        }
    }

    private static func request(_ alert: ReminderAlert, sound: UNNotificationSound?) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = sound
        content.userInfo = ["entry": alert.entryID.uuidString]
        content.threadIdentifier = alert.entryID.uuidString
        content.categoryIdentifier = switch (alert.isTask, alert.isLead) {
        case (true, false): Category.dueTask
        case (false, false): Category.due
        case (true, true): Category.leadTask
        case (false, true): ""
        }
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: alert.fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        return UNNotificationRequest(identifier: alert.id, content: content, trigger: trigger)
    }

    // MARK: Actions on a notification

    private enum Category {
        static let dueTask = "reminder.due.task"
        static let due = "reminder.due"
        static let leadTask = "reminder.lead.task"
    }

    private enum Action {
        static let done = "reminder.done"
        static let snooze = "reminder.snooze"
    }

    private static var categories: Set<UNNotificationCategory> {
        let done = UNNotificationAction(identifier: Action.done, title: L("Đánh dấu xong"))
        let snooze = UNNotificationAction(identifier: Action.snooze, title: L("Nhắc lại sau 10 phút"))
        return [
            UNNotificationCategory(identifier: Category.dueTask, actions: [done, snooze], intentIdentifiers: []),
            UNNotificationCategory(identifier: Category.due, actions: [snooze], intentIdentifiers: []),
            UNNotificationCategory(identifier: Category.leadTask, actions: [done], intentIdentifiers: []),
        ]
    }

    /// While the popover is open TwodayNote is the active app: show the
    /// notification anyway, with its sound.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let action = response.actionIdentifier
        let id = (response.notification.request.content.userInfo["entry"] as? String).flatMap(UUID.init)
        await MainActor.run { ReminderCenter.shared.handle(action, entry: id) }
    }

    private func handle(_ action: String, entry id: UUID?) {
        guard let id else { return }
        let app = AppDelegate.shared
        switch action {
        case Action.done: app.model.finishFromReminder(id)
        case Action.snooze: app.model.snooze(id)
        default: app.showEntry(id)
        }
    }

    // MARK: Settings > Nhắc nhở > Âm thanh

    /// Plays the chosen sound, for Nghe thử.
    func preview(_ sound: ReminderSound) {
        switch sound {
        case .chime:
            Bundle.main.url(forResource: ReminderSound.fileName, withExtension: nil)
                .flatMap { NSSound(contentsOf: $0, byReference: true) }?.play()
        // The alert sound picked in System Settings > Sound.
        case .system: NSSound.beep()
        case .none: break
        }
    }
}

/// The sound a reminder plays.
enum ReminderSound: String, CaseIterable, Identifiable {
    /// Sounds/TwodayNote-Reminder.wav, made by tools/make_sound.swift.
    case chime, system, none

    var id: String { rawValue }
    static let fileName = "TwodayNote-Reminder.wav"

    var title: String {
        switch self {
        case .chime: L("Chuông TwodayNote")
        case .system: L("Âm thanh mặc định")
        case .none: L("Không có âm thanh")
        }
    }

    var notificationSound: UNNotificationSound? {
        switch self {
        // Falls back to the default sound when the file is missing (a bare swift run).
        case .chime: Bundle.main.url(forResource: Self.fileName, withExtension: nil) == nil
            ? .default : UNNotificationSound(named: UNNotificationSoundName(Self.fileName))
        case .system: .default
        case .none: nil
        }
    }

}
