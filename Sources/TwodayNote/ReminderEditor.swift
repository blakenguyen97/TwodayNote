import SwiftUI
import TwodayNoteKit

/// Right click on a block > Nhắc nhở…: the day and time, how many days
/// before to notify, over the whole popover. Return saves, Esc cancels.
struct ReminderEditor: View {
    @Environment(AppModel.self) private var model
    let entry: Entry
    // State as a stored property: the @State macro needs Xcode (see CLAUDE.md).
    private let dueState: State<Date>
    private let leadState: State<Int>

    init(entry: Entry) {
        self.entry = entry
        dueState = State(initialValue: entry.reminder?.due ?? Reminders.suggestedDue(day: entry.isLater ? nil : entry.day))
        leadState = State(initialValue: entry.reminder?.leadDays ?? Prefs.reminderLead)
    }

    private var due: Date { dueState.wrappedValue }
    private var lead: Int { leadState.wrappedValue }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding([.horizontal, .top], Space.lg)
            Form {
                Section {
                    quickChoices
                    DatePicker(L("Ngày"), selection: dueState.projectedValue, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .frame(maxWidth: .infinity)
                    DatePicker(L("Giờ"), selection: dueState.projectedValue, displayedComponents: .hourAndMinute)
                    Picker(L("Báo trước"), selection: leadState.projectedValue) {
                        ForEach(Reminders.leadChoices, id: \.self) { Text(Reminders.leadTitle($0)).tag($0) }
                    }
                } footer: {
                    summary
                }
            }
            .formStyle(.grouped)
            .scrollBounceBehavior(.basedOnSize)
            buttons
                .padding([.horizontal, .bottom], Space.lg)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Content, not a floating control: no glass. The grouped Form's own
        // color, solid in dark mode too (`.background` lets the list show through).
        .background(Color(nsColor: .windowBackgroundColor))
        .gridArea("reminder", inset: Space.lg)
        // Nothing types underneath while it is open.
        .onAppear { AppDelegate.shared.popoverWindow?.makeFirstResponder(nil) }
        .onDisappear { model.focusTick += 1 }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
            Label {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(entry.reminder == nil ? L("Đặt nhắc nhở") : L("Sửa nhắc nhở"))
                        .font(.title3.weight(.semibold))
                    Text(entry.text.isEmpty ? L("Ảnh") : entry.text)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            } icon: {
                Image(systemName: "bell")
                    .foregroundStyle(Palette.accentText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .gridProbe("reminder-title", area: "reminder")
        }
    }

    /// One click for the usual times.
    private var quickChoices: some View {
        let now = Date.now
        let calendar = Calendar.current
        let today = Day.start(of: now)
        var choices: [(String, Date)] = [(L("Sau 1 giờ"), calendar.dateInterval(of: .minute, for: now.addingTimeInterval(3600))?.start ?? now)]
        if let evening = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: today), evening > now.addingTimeInterval(3600) {
            choices.append((L("Tối nay"), evening))
        }
        if let morning = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: Day.adding(1, to: today)) {
            choices.append((L("Sáng mai"), morning))
        }
        return HStack(spacing: Space.sm) {
            ForEach(choices, id: \.0) { title, date in
                Button(title) { dueState.wrappedValue = date }
                    .help(Reminders.label(date, now: now))
            }
        }
        .controlSize(.small)
        .frame(maxWidth: .infinity)
    }

    /// When the notifications will come, or why Lưu is off.
    private var summary: some View {
        let now = Date.now
        let early = Calendar.current.date(byAdding: .day, value: -lead, to: due)
        let text: String
        if due <= now {
            text = L("Giờ này đã qua, chọn giờ khác.")
        } else if lead > 0, let early, early > now {
            text = L("Thông báo {} và {}.", Reminders.label(early, now: now, inSentence: true),
                     Reminders.label(due, now: now, inSentence: true))
        } else {
            text = L("Thông báo {}.", Reminders.label(due, now: now, inSentence: true))
        }
        return Text(text)
            .foregroundStyle(due <= now ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var buttons: some View {
        HStack(spacing: Space.sm) {
            if entry.reminder != nil {
                Button(L("Bỏ nhắc nhở"), role: .destructive) {
                    model.reminderEditor = nil
                    model.setReminder(entry.id, nil)
                }
            }
            Spacer(minLength: Space.sm)
            Button(L("Huỷ")) { model.reminderEditor = nil }
                .keyboardShortcut(.cancelAction)
            Button(L("Lưu")) {
                model.reminderEditor = nil
                model.setReminder(entry.id, Reminder(due: due, leadDays: lead))
            }
            .keyboardShortcut(.defaultAction)
            .buttonStyle(.borderedProminent)
            .disabled(due <= .now)
        }
        .gridProbe("reminder-buttons", area: "reminder", edge: nil)
    }
}

/// Under a block's text: when its reminder comes. Orange once it is due
/// and still to do. Click it to change the reminder.
struct ReminderBadge: View {
    let reminder: Reminder
    let action: () -> Void

    var body: some View {
        // Turns orange when the time comes, with the popover open.
        TimelineView(.everyMinute) { context in
            let overdue = reminder.due <= context.date
            Button(action: action) {
                Label(Reminders.label(reminder.due, now: context.date), systemImage: overdue ? "bell.badge.fill" : "bell")
                    .font(.caption)
                    .foregroundStyle(overdue ? AnyShapeStyle(.orange) : AnyShapeStyle(Palette.accentText))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(overdue ? L("Đã tới hạn. Bấm để đặt lại") : reminderHelp)
            .accessibilityLabel(L("Nhắc nhở: {}", Reminders.label(reminder.due, now: context.date)))
        }
    }

    private var reminderHelp: String {
        reminder.leadDays == 0 ? L("Bấm để sửa nhắc nhở")
                               : L("{}. Bấm để sửa nhắc nhở", Reminders.leadTitle(reminder.leadDays))
    }
}
