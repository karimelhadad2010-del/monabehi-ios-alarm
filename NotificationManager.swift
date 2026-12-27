import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    static let categoryIdentifier = "DATE_ALARM_CATEGORY"
    static let snoozeActionIdentifier = "SNOOZE_ACTION"
    static let dismissActionIdentifier = "DISMISS_ACTION"

    private let center = UNUserNotificationCenter.current()

    private init() {}

    func configureCategories() {
        let snooze = UNNotificationAction(
            identifier: Self.snoozeActionIdentifier,
            title: "غفوة",
            options: []
        )
        let dismiss = UNNotificationAction(
            identifier: Self.dismissActionIdentifier,
            title: "إيقاف المنبه",
            options: [.destructive]
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [snooze, dismiss],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        center.setNotificationCategories([category])
    }

    func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    func schedule(alarm: AlarmItem) {
        cancel(id: alarm.id)

        guard alarm.isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = alarm.title
        content.body = alarm.note.isEmpty ? "حان موعد المنبه المحدد." : alarm.note
        content.sound = .default
        content.categoryIdentifier = Self.categoryIdentifier
        content.userInfo = [
            "alarmID": alarm.id.uuidString,
            "snoozeMinutes": alarm.snoozeMinutes
        ]
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        let calendar = Calendar.current
        let components: DateComponents
        let repeats: Bool

        switch alarm.repeatRule {
        case .none:
            guard alarm.date > Date() else { return }
            components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: alarm.date)
            repeats = false
        case .daily:
            components = calendar.dateComponents([.hour, .minute], from: alarm.date)
            repeats = true
        case .weekly:
            components = calendar.dateComponents([.weekday, .hour, .minute], from: alarm.date)
            repeats = true
        case .monthly:
            components = calendar.dateComponents([.day, .hour, .minute], from: alarm.date)
            repeats = true
        case .yearly:
            components = calendar.dateComponents([.month, .day, .hour, .minute], from: alarm.date)
            repeats = true
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: repeats)
        let request = UNNotificationRequest(
            identifier: alarm.id.uuidString,
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error = error {
                print("Failed to schedule alarm: \(error.localizedDescription)")
            }
        }
    }

    func scheduleSnooze(for alarm: AlarmItem, minutes: Int) {
        let content = UNMutableNotificationContent()
        content.title = "غفوة: \(alarm.title)"
        content.body = alarm.note.isEmpty ? "تذكير بعد الغفوة." : alarm.note
        content.sound = .default
        content.categoryIdentifier = Self.categoryIdentifier
        content.userInfo = [
            "alarmID": alarm.id.uuidString,
            "snoozeMinutes": minutes
        ]
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(max(1, minutes) * 60),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "\(alarm.id.uuidString)_snooze",
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    func cancel(id: UUID) {
        let base = id.uuidString
        center.removePendingNotificationRequests(withIdentifiers: [base, "\(base)_snooze"])
        center.removeDeliveredNotifications(withIdentifiers: [base, "\(base)_snooze"])
    }
}
