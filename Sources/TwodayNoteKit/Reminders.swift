import Foundation

/// A block's reminder: a notification at `due`, and one `leadDays` earlier
/// at the same time of day. Any kind of block but a heading, on any tab.
public struct Reminder: Codable, Hashable, Sendable {
    public var due: Date
    /// 0: only when it is due.
    public var leadDays: Int

    public init(due: Date, leadDays: Int = 0) {
        self.due = due
        self.leadDays = max(0, leadDays)
    }
}

/// One notification to schedule. The id changes when anything it shows
/// changes, so the app replaces it by comparing ids.
public struct ReminderAlert: Hashable, Sendable {
    public var id: String
    public var entryID: UUID
    public var fireDate: Date
    /// The early notice, `leadDays` before the due time.
    public var isLead: Bool
    public var isTask: Bool
    public var title: String
    public var body: String
}

/// The rules for reminders: when they fire, what they say, and how a block shows them.
public enum Reminders {
    /// The choices for "Báo trước", in days.
    public static let leadChoices = [0, 1, 2, 3, 7]
    /// Every scheduled notification id starts with this.
    public static let idPrefix = "reminder."
    /// macOS keeps the 64 soonest; the rest wait for the next sync.
    public static let maxScheduled = 60
    /// "Nhắc lại sau 10 phút" on a notification.
    public static let snooze: TimeInterval = 10 * 60

    /// "Chỉ khi tới hạn", "Trước 1 ngày", "Trước 1 tuần".
    public static func leadTitle(_ days: Int) -> String {
        switch days {
        case 0: L("Chỉ khi tới hạn")
        case 1: L("Trước 1 ngày")
        case 7: L("Trước 1 tuần")
        default: L("Trước {} ngày", days)
        }
    }

    /// The notifications for every block with a reminder that has not
    /// fired yet, soonest first. Done tasks and headings have none.
    /// `soundKey` goes into the ids, so a new sound replaces them all.
    public static func alerts(for entries: [Entry], now: Date = .now, soundKey: String = "",
                              calendar: Calendar = .current, lang: Lang = .current) -> [ReminderAlert] {
        var out: [ReminderAlert] = []
        for entry in entries {
            guard let reminder = entry.reminder, !entry.isDone, entry.kind != .heading else { continue }
            let name = displayName(entry, lang: lang)
            let isTask = entry.kind == .task
            if reminder.due > now {
                out.append(alert(entry, fire: reminder.due, isLead: false, isTask: isTask, soundKey: soundKey,
                                 title: name,
                                 body: Strings.text("Tới hạn lúc {}", [time(reminder.due, calendar: calendar)], lang: lang)))
            }
            if reminder.leadDays > 0,
               let early = calendar.date(byAdding: .day, value: -reminder.leadDays, to: reminder.due), early > now {
                let ahead = switch reminder.leadDays {
                case 1: Strings.text("Còn 1 ngày", [], lang: lang)
                case 7: Strings.text("Còn 1 tuần", [], lang: lang)
                default: Strings.text("Còn {} ngày", [reminder.leadDays], lang: lang)
                }
                out.append(alert(entry, fire: early, isLead: true, isTask: isTask, soundKey: soundKey,
                                 title: name,
                                 body: Strings.text("{}: hạn {}", [ahead, label(reminder.due, now: now, calendar: calendar,
                                                                               lang: lang, inSentence: true)], lang: lang)))
            }
        }
        return Array(out.sorted { $0.fireDate < $1.fireDate }.prefix(maxScheduled))
    }

    private static func alert(_ entry: Entry, fire: Date, isLead: Bool, isTask: Bool, soundKey: String,
                              title: String, body: String) -> ReminderAlert {
        let what = "\(title)|\(body)|\(isTask)|\(soundKey)"
        let id = "\(idPrefix)\(entry.id.uuidString).\(isLead ? "lead" : "due").\(Int(fire.timeIntervalSince1970)).\(hash(what))"
        return ReminderAlert(id: id, entryID: entry.id, fireDate: fire, isLead: isLead, isTask: isTask, title: title, body: body)
    }

    /// The block's first line, or "Ảnh" for a block made of an image.
    static func displayName(_ entry: Entry, lang: Lang) -> String {
        let line = entry.text.split(separator: "\n").first.map(String.init) ?? ""
        if line.isEmpty { return Strings.text("Ảnh", [], lang: lang) }
        return line.count > 80 ? String(line.prefix(79)) + "…" : line
    }

    /// FNV-1a: the same every launch, unlike `hashValue`.
    static func hash(_ text: String) -> String {
        var h: UInt64 = 0xcbf29ce484222325
        for byte in text.utf8 { h = (h ^ UInt64(byte)) &* 0x100000001b3 }
        return String(h, radix: 36)
    }

    /// Past due and still to do.
    public static func isOverdue(_ entry: Entry, now: Date = .now) -> Bool {
        guard let reminder = entry.reminder, !entry.isDone else { return false }
        return reminder.due <= now
    }

    /// "09:00".
    public static func time(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    /// Beside a block: "Hôm nay 17:00", "Ngày mai 09:00", "T6 28/11 09:00";
    /// "Today 17:00", "Fri 11/28 09:00". `inSentence`: "ngày mai 09:00".
    public static func label(_ due: Date, now: Date = .now, calendar: Calendar = .current, lang: Lang = .current,
                             inSentence: Bool = false) -> String {
        let offset = Day.daysLate(from: now, today: due, calendar: calendar)
        let day: String
        switch offset {
        case -1, 0, 1:
            let word = Day.label(offset: offset, today: now, calendar: calendar, lang: lang)
            day = inSentence ? word.lowercased(with: lang.locale) : word
        default: day = "\(Day.shortWeekday(due, calendar: calendar, lang: lang)) \(Day.short(due, calendar: calendar, lang: lang))"
        }
        return "\(day) \(time(due, calendar: calendar))"
    }

    /// Where a new reminder starts: 9:00 on the block's day when that is
    /// still ahead, else the next whole hour. Xem sau has no day: tomorrow 9:00.
    public static func suggestedDue(day: Date?, now: Date = .now, calendar: Calendar = .current) -> Date {
        let base = day.map { Day.start(of: $0, calendar: calendar) } ?? Day.adding(1, to: now, calendar: calendar)
        if let nine = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: base), nine > now.addingTimeInterval(15 * 60) {
            return nine
        }
        let hour = calendar.dateInterval(of: .hour, for: now)?.start ?? now
        return hour.addingTimeInterval(60 * 60)
    }
}
