import Foundation
import UserNotifications

/// Daily local reminders for the morning and evening routine.
///
/// Local notifications only: nothing leaves the device and no push service
/// is involved. The enabled flag and the two times live in UserDefaults; the
/// schedule itself is owned by iOS and rebuilt from them on every change.
final class RoutineReminders {
    static let shared = RoutineReminders()

    enum Slot: String, CaseIterable {
        case morning, evening

        var identifier: String { "routine.reminder.\(rawValue)" }
        var defaultTime: DateComponents {
            self == .morning ? DateComponents(hour: 8, minute: 30) : DateComponents(hour: 21, minute: 30)
        }
    }

    private let defaults: UserDefaults
    private let center: UNUserNotificationCenter
    private static let enabledKey = "routineRemindersEnabled"

    init(defaults: UserDefaults = .standard, center: UNUserNotificationCenter = .current()) {
        self.defaults = defaults
        self.center = center
    }

    var isEnabled: Bool { defaults.bool(forKey: Self.enabledKey) }

    /// Hour and minute for a slot, the default until the user picks one.
    func time(for slot: Slot) -> DateComponents {
        let key = "routineReminderTime.\(slot.rawValue)"
        guard let stored = defaults.array(forKey: key) as? [Int], stored.count == 2 else {
            return slot.defaultTime
        }
        return DateComponents(hour: stored[0], minute: stored[1])
    }

    func setTime(_ components: DateComponents, for slot: Slot) {
        let hour = components.hour ?? slot.defaultTime.hour ?? 0
        let minute = components.minute ?? 0
        defaults.set([hour, minute], forKey: "routineReminderTime.\(slot.rawValue)")
        if isEnabled { schedule() }
    }

    /// Asks for permission the first time, then schedules both reminders.
    /// Returns false when the user has notifications turned off for the app.
    @discardableResult
    func enable() async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        defaults.set(granted, forKey: Self.enabledKey)
        if granted { schedule() }
        return granted
    }

    func disable() {
        defaults.set(false, forKey: Self.enabledKey)
        center.removePendingNotificationRequests(withIdentifiers: Slot.allCases.map(\.identifier))
    }

    /// Replaces both pending requests with the current times. Same
    /// identifiers, so a reschedule never stacks duplicates.
    func schedule() {
        for slot in Slot.allCases {
            let content = UNMutableNotificationContent()
            content.title = NSLocalizedString("reminder_\(slot.rawValue)_title", comment: "")
            content.body = NSLocalizedString("reminder_\(slot.rawValue)_body", comment: "")
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: time(for: slot), repeats: true)
            center.add(UNNotificationRequest(identifier: slot.identifier, content: content, trigger: trigger))
        }
    }
}
