import Foundation
import Testing
@testable import TwodayNoteKit

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
    return calendar
}()

/// Thursday, 5 November 2026, at `hour`.
private func thursday(_ hour: Int, _ minute: Int = 0, plusDays: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 11, day: 5 + plusDays, hour: hour, minute: minute))!
}

@Test("A reminder fires when due and, with Báo trước, days earlier at the same time")
func dueAndLead() {
    let now = thursday(10)
    var entry = Entry(text: "Nộp báo cáo", kind: .task, day: now, order: 0)
    entry.reminder = Reminder(due: thursday(9, plusDays: 3), leadDays: 2)
    let alerts = Reminders.alerts(for: [entry], now: now, calendar: calendar, lang: .vi)
    #expect(alerts.count == 2)
    #expect(alerts[0].isLead && alerts[0].fireDate == thursday(9, plusDays: 1))
    #expect(alerts[0].title == "Nộp báo cáo")
    #expect(alerts[0].body == "Còn 2 ngày: hạn CN 8/11 09:00")
    #expect(!alerts[1].isLead && alerts[1].fireDate == thursday(9, plusDays: 3))
    #expect(alerts[1].body == "Tới hạn lúc 09:00")
    #expect(alerts.allSatisfy { $0.id.hasPrefix(Reminders.idPrefix) && $0.isTask })
}

@Test("An early notice already past is skipped; a reminder past due has none")
func pastAlerts() {
    let now = thursday(10)
    var entry = Entry(text: "Gọi Lan", kind: .note, day: now, order: 0)
    entry.reminder = Reminder(due: thursday(17), leadDays: 1)
    #expect(Reminders.alerts(for: [entry], now: now, calendar: calendar).map(\.isLead) == [false])
    entry.reminder = Reminder(due: thursday(9), leadDays: 1)
    #expect(Reminders.alerts(for: [entry], now: now, calendar: calendar).isEmpty)
    #expect(Reminders.isOverdue(entry, now: now))
}

@Test("Done tasks and headings get no notification")
func doneAndHeadings() {
    let now = thursday(10)
    var task = Entry(text: "Xong rồi", kind: .task, day: now, order: 0, isDone: true)
    task.reminder = Reminder(due: thursday(17))
    var heading = Entry(text: "Chiều", kind: .heading, day: now, order: 1)
    heading.reminder = Reminder(due: thursday(17))
    #expect(Reminders.alerts(for: [task, heading], now: now, calendar: calendar).isEmpty)
    #expect(!Reminders.isOverdue(task, now: thursday(18)))
}

@Test("The id changes with the text, the time, and the sound")
func idsTrackContent() {
    let now = thursday(10)
    var entry = Entry(text: "Họp", kind: .task, day: now, order: 0)
    entry.reminder = Reminder(due: thursday(15))
    let first = Reminders.alerts(for: [entry], now: now, calendar: calendar)[0].id
    #expect(Reminders.alerts(for: [entry], now: now, calendar: calendar)[0].id == first)
    #expect(Reminders.alerts(for: [entry], now: now, soundKey: "none", calendar: calendar)[0].id != first)
    entry.text = "Họp nhóm"
    #expect(Reminders.alerts(for: [entry], now: now, calendar: calendar)[0].id != first)
}

@Test("Setting, clearing, snoozing; headings take none")
func notebookReminders() {
    let now = thursday(10)
    var book = Notebook()
    let task = book.add("Đặt vé", defaultKind: .task, day: now)!
    let reminder = Reminder(due: thursday(20), leadDays: 1)
    #expect(book.setReminder(task.id, reminder)?.reminder == nil)
    #expect(book.entries[0].reminder == reminder)
    #expect(book.setReminder(task.id, reminder) == nil)
    book.snooze(task.id, now: thursday(20, 1))
    #expect(book.entries[0].reminder == Reminder(due: thursday(20, 11), leadDays: 1))
    book.setKind(task.id, .heading)
    #expect(book.entries[0].reminder == nil)
    #expect(book.setReminder(task.id, reminder) == nil)
}

@Test("Notes saved before reminders still load, and a reminder survives a save")
func reminderCodable() throws {
    var book = Notebook()
    let entry = book.add("Đi khám", defaultKind: .task, day: thursday(8))!
    let old = try JSONEncoder().encode(book)
    #expect(try JSONDecoder().decode(Notebook.self, from: old).entries[0].reminder == nil)
    book.setReminder(entry.id, Reminder(due: thursday(14), leadDays: 3))
    let saved = try JSONEncoder().encode(book)
    #expect(try JSONDecoder().decode(Notebook.self, from: saved).entries[0].reminder == Reminder(due: thursday(14), leadDays: 3))
}

@Test("Labels beside a block, in both languages")
func reminderLabels() {
    let now = thursday(10)
    #expect(Reminders.label(thursday(17), now: now, calendar: calendar, lang: .vi) == "Hôm nay 17:00")
    #expect(Reminders.label(thursday(9, 5, plusDays: 1), now: now, calendar: calendar, lang: .vi) == "Ngày mai 09:05")
    #expect(Reminders.label(thursday(8, plusDays: -1), now: now, calendar: calendar, lang: .en) == "Yesterday 08:00")
    #expect(Reminders.label(thursday(9, plusDays: 22), now: now, calendar: calendar, lang: .vi) == "T6 27/11 09:00")
    #expect(Reminders.label(thursday(9, plusDays: 22), now: now, calendar: calendar, lang: .en) == "Fri 11/27 09:00")
    #expect(Reminders.label(thursday(9, plusDays: 1), now: now, calendar: calendar, lang: .vi, inSentence: true) == "ngày mai 09:00")
    #expect(Reminders.leadTitle(0) == "Chỉ khi tới hạn" || Lang.current == .en)
}

@Test("A new reminder starts at 9:00 on the block's day, or the next whole hour")
func reminderSuggested() {
    #expect(Reminders.suggestedDue(day: thursday(0, plusDays: 1), now: thursday(14, 20), calendar: calendar) == thursday(9, plusDays: 1))
    #expect(Reminders.suggestedDue(day: thursday(0), now: thursday(14, 20), calendar: calendar) == thursday(15))
    #expect(Reminders.suggestedDue(day: thursday(0), now: thursday(7), calendar: calendar) == thursday(9))
    #expect(Reminders.suggestedDue(day: nil, now: thursday(22), calendar: calendar) == thursday(9, plusDays: 1))
}
