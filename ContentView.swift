import SwiftUI
import UserNotifications

struct ContentView: View {
    @EnvironmentObject private var store: AlarmStore

    @State private var selectedTab: ViewMode = .list
    @State private var selectedCalendarDate = Date()
    @State private var showAddSheet = false
    @State private var editingAlarm: AlarmItem?
    @State private var notifAuthorized = true
    @State private var now = Date()

    private let clockTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    enum ViewMode: String, CaseIterable {
        case list = "القائمة"
        case calendar = "التقويم"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerCard
                    .padding(.horizontal)
                    .padding(.top, 8)

                Picker("طريقة العرض", selection: $selectedTab) {
                    ForEach(ViewMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 10)

                if selectedTab == .list {
                    alarmsListView
                } else {
                    calendarView
                }
            }
            .navigationTitle("منبّهي")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editingAlarm = nil
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                    .accessibilityLabel("إضافة منبه جديد")
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddAlarmView(
                    initialAlarm: nil,
                    initialDate: selectedTab == .calendar ? defaultDateForCalendarDay() : Date().addingTimeInterval(3600)
                ) { newAlarm in
                    store.add(newAlarm)
                }
            }
            .sheet(item: $editingAlarm) { alarm in
                AddAlarmView(initialAlarm: alarm) { updated in
                    store.update(updated)
                }
            }
            .onReceive(clockTimer) { value in
                now = value
            }
            .onAppear {
                checkNotificationPermission()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(now, style: .time)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Spacer()
                if let next = nextUpcomingAlarm {
                    Text(countdownText(to: next.nextTriggerDate))
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.14))
                        .foregroundStyle(Color.accentColor)
                        .clipShape(Capsule())
                }
            }

            Text(formattedGregorianAndHijri(now))
                .font(.footnote)
                .foregroundStyle(.secondary)

            if !notifAuthorized {
                Button {
                    NotificationManager.shared.requestAuthorization { granted in
                        notifAuthorized = granted
                    }
                } label: {
                    Label("فعّل الإشعارات ليصلك المنبه والشاشة مغلقة", systemImage: "bell.badge.fill")
                        .font(.caption.weight(.semibold))
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var alarmsListView: some View {
        Group {
            if store.alarms.isEmpty {
                ContentUnavailableView(
                    "لا توجد منبهات",
                    systemImage: "alarm",
                    description: Text("اضغط على + لإضافة منبه مرتبط بتاريخ محدد.")
                )
            } else {
                List {
                    ForEach(store.alarms) { alarm in
                        alarmRow(alarm)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.delete(id: alarm.id)
                                } label: {
                                    Label("حذف", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    editingAlarm = alarm
                                } label: {
                                    Label("تعديل", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
    }

    private var calendarView: some View {
        VStack(spacing: 8) {
            DatePicker(
                "اختر اليوم",
                selection: $selectedCalendarDate,
                displayedComponents: [.date]
            )
            .datePickerStyle(.graphical)
            .padding(.horizontal)

            let dayAlarms = store.alarms.filter {
                Calendar.current.isDate($0.nextTriggerDate, inSameDayAs: selectedCalendarDate) ||
                Calendar.current.isDate($0.date, inSameDayAs: selectedCalendarDate)
            }

            if dayAlarms.isEmpty {
                VStack(spacing: 10) {
                    Text("لا توجد منبهات في هذا اليوم")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("إضافة منبه لهذا اليوم") {
                        editingAlarm = nil
                        showAddSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxHeight: .infinity)
            } else {
                List(dayAlarms) { alarm in
                    alarmRow(alarm)
                }
                .listStyle(.insetGrouped)
            }
        }
    }

    private func alarmRow(_ alarm: AlarmItem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(alarm.nextTriggerDate, style: .time)
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(alarm.isEnabled ? .primary : .secondary)

                    if alarm.isEnabled && alarm.nextTriggerDate > now {
                        Text(countdownText(to: alarm.nextTriggerDate))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.12))
                            .foregroundStyle(Color.accentColor)
                            .clipShape(Capsule())
                    } else if alarm.isPastOneTime {
                        Text("منتهي")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.15))
                            .foregroundStyle(.secondary)
                            .clipShape(Capsule())
                    }
                }

                Text(alarm.title)
                    .font(.headline)
                    .foregroundStyle(alarm.isEnabled ? .primary : .secondary)

                HStack(spacing: 8) {
                    Label(shortDate(alarm.nextTriggerDate), systemImage: "calendar")
                    Label(alarm.category.label, systemImage: alarm.category.systemImage)
                    if alarm.repeatRule != .none {
                        Label(alarm.repeatRule.label, systemImage: "repeat")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

                if !alarm.note.isEmpty {
                    Text(alarm.note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 4)

            Toggle("", isOn: Binding(
                get: { alarm.isEnabled },
                set: { _ in store.toggle(id: alarm.id) }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            editingAlarm = alarm
        }
    }

    private var nextUpcomingAlarm: AlarmItem? {
        store.alarms
            .filter { $0.isEnabled && $0.nextTriggerDate > now }
            .min { $0.nextTriggerDate < $1.nextTriggerDate }
    }

    private func defaultDateForCalendarDay() -> Date {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: Date())
        let targetHour = min(23, max(9, hour + 1))
        return cal.date(bySettingHour: targetHour, minute: 0, second: 0, of: selectedCalendarDate) ?? selectedCalendarDate
    }

    private func formattedGregorianAndHijri(_ date: Date) -> String {
        let g = DateFormatter()
        g.locale = Locale(identifier: "ar_EG")
        g.dateStyle = .full

        let h = DateFormatter()
        h.locale = Locale(identifier: "ar_EG")
        h.calendar = Calendar(identifier: .islamicUmmAlQura)
        h.dateStyle = .medium

        return "\(g.string(from: date)) • \(h.string(from: date))"
    }

    private func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ar_EG")
        f.dateStyle = .medium
        return f.string(from: date)
    }

    private func countdownText(to target: Date) -> String {
        let seconds = Int(target.timeIntervalSince(now))
        if seconds <= 0 { return "الآن" }
        let days = seconds / 86400
        let hours = (seconds % 86400) / 3600
        let minutes = (seconds % 3600) / 60

        if days > 0 { return "بعد \(days) يوم و\(hours) س" }
        if hours > 0 { return "بعد \(hours) س و\(minutes) د" }
        if minutes > 0 { return "بعد \(minutes) د" }
        return "بعد \(seconds) ث"
    }

    private func checkNotificationPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                notifAuthorized = (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
            }
        }
    }
}
