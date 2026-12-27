import Foundation
import Combine

enum RepeatRule: String, CaseIterable, Codable, Identifiable {
    case none
    case daily
    case weekly
    case monthly
    case yearly

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: return "مرة واحدة (تاريخ محدد)"
        case .daily: return "يومياً"
        case .weekly: return "أسبوعياً"
        case .monthly: return "شهرياً"
        case .yearly: return "سنوياً"
        }
    }
}

enum AlarmCategory: String, CaseIterable, Codable, Identifiable {
    case general
    case work
    case personal
    case health
    case travel
    case event

    var id: String { rawValue }

    var label: String {
        switch self {
        case .general: return "عام"
        case .work: return "عمل"
        case .personal: return "شخصي"
        case .health: return "صحة"
        case .travel: return "سفر"
        case .event: return "مناسبة"
        }
    }

    var systemImage: String {
        switch self {
        case .general: return "bell.fill"
        case .work: return "briefcase.fill"
        case .personal: return "person.fill"
        case .health: return "cross.case.fill"
        case .travel: return "airplane"
        case .event: return "calendar.badge.clock"
        }
    }
}

struct AlarmItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var note: String = ""
    var date: Date
    var repeatRule: RepeatRule = .none
    var category: AlarmCategory = .general
    var snoozeMinutes: Int = 10
    var isEnabled: Bool = true
    var createdAt: Date = Date()

    var isPastOneTime: Bool {
        repeatRule == .none && date <= Date()
    }

    var nextTriggerDate: Date {
        if repeatRule == .none {
            return date
        }
        let cal = Calendar.current
        let now = Date()
        var candidate = date
        var guardCount = 0

        while candidate <= now && guardCount < 500 {
            switch repeatRule {
            case .daily:
                candidate = cal.date(byAdding: .day, value: 1, to: candidate) ?? candidate
            case .weekly:
                candidate = cal.date(byAdding: .weekOfYear, value: 1, to: candidate) ?? candidate
            case .monthly:
                candidate = cal.date(byAdding: .month, value: 1, to: candidate) ?? candidate
            case .yearly:
                candidate = cal.date(byAdding: .year, value: 1, to: candidate) ?? candidate
            case .none:
                break
            }
            guardCount += 1
        }
        return candidate
    }
}

@MainActor
final class AlarmStore: ObservableObject {
    @Published var alarms: [AlarmItem] = []

    private let storageKey = "monabehi_ios_alarms_v1"

    init() {
        load()
    }

    func add(_ alarm: AlarmItem) {
        alarms.append(alarm)
        sortAlarms()
        save()
        if alarm.isEnabled {
            NotificationManager.shared.schedule(alarm: alarm)
        }
    }

    func update(_ alarm: AlarmItem) {
        guard let idx = alarms.firstIndex(where: { $0.id == alarm.id }) else { return }
        alarms[idx] = alarm
        sortAlarms()
        save()
        NotificationManager.shared.cancel(id: alarm.id)
        if alarm.isEnabled {
            NotificationManager.shared.schedule(alarm: alarm)
        }
    }

    func toggle(id: UUID) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        alarms[idx].isEnabled.toggle()
        let updated = alarms[idx]
        save()
        if updated.isEnabled {
            if updated.repeatRule != .none && updated.date <= Date() {
                alarms[idx].date = updated.nextTriggerDate
                save()
            }
            NotificationManager.shared.schedule(alarm: alarms[idx])
        } else {
            NotificationManager.shared.cancel(id: updated.id)
        }
    }

    func delete(id: UUID) {
        alarms.removeAll { $0.id == id }
        save()
        NotificationManager.shared.cancel(id: id)
    }

    func markCompleted(id: UUID) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        if alarms[idx].repeatRule == .none {
            alarms[idx].isEnabled = false
        } else {
            alarms[idx].date = alarms[idx].nextTriggerDate
        }
        save()
    }

    func snooze(id: UUID, minutes: Int? = nil) {
        guard let idx = alarms.firstIndex(where: { $0.id == id }) else { return }
        let snoozeMin = minutes ?? alarms[idx].snoozeMinutes
        let newDate = Date().addingTimeInterval(TimeInterval(snoozeMin * 60))
        alarms[idx].date = newDate
        alarms[idx].isEnabled = true
        save()
        NotificationManager.shared.scheduleSnooze(for: alarms[idx], minutes: snoozeMin)
    }

    private func sortAlarms() {
        alarms.sort { lhs, rhs in
            if lhs.isEnabled != rhs.isEnabled {
                return lhs.isEnabled && !rhs.isEnabled
            }
            return lhs.nextTriggerDate < rhs.nextTriggerDate
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(alarms) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([AlarmItem].self, from: data) {
            alarms = decoded
            sortAlarms()
            return
        }

        // Seed one clean sample alarm for tomorrow morning on first run
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        let sample = Calendar.current.date(bySettingHour: 9, minute: 30, second: 0, of: tomorrow) ?? tomorrow
        alarms = [
            AlarmItem(
                title: "موعد مهم — مثال جاهز",
                note: "يمكنك تعديل هذا المنبه أو حذفه بالسحب.",
                date: sample,
                repeatRule: .none,
                category: .work,
                snoozeMinutes: 10,
                isEnabled: false
            )
        ]
    }
}
