import SwiftUI

struct AddAlarmView: View {
    @Environment(\.dismiss) private var dismiss

    let initialAlarm: AlarmItem?
    let initialDate: Date
    let onSave: (AlarmItem) -> Void

    @State private var title: String
    @State private var note: String
    @State private var selectedDate: Date
    @State private var repeatRule: RepeatRule
    @State private var category: AlarmCategory
    @State private var snoozeMinutes: Int
    @State private var showPastDateAlert = false

    private let snoozeOptions = [5, 10, 15, 30]

    init(
        initialAlarm: AlarmItem? = nil,
        initialDate: Date = Date().addingTimeInterval(3600),
        onSave: @escaping (AlarmItem) -> Void
    ) {
        self.initialAlarm = initialAlarm
        self.initialDate = initialDate
        self.onSave = onSave

        _title = State(initialValue: initialAlarm?.title ?? "")
        _note = State(initialValue: initialAlarm?.note ?? "")
        _selectedDate = State(initialValue: initialAlarm?.date ?? initialDate)
        _repeatRule = State(initialValue: initialAlarm?.repeatRule ?? .none)
        _category = State(initialValue: initialAlarm?.category ?? .general)
        _snoozeMinutes = State(initialValue: initialAlarm?.snoozeMinutes ?? 10)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("تفاصيل المنبه") {
                    TextField("عنوان المنبه (مثال: موعد الطبيب)", text: $title)
                    TextField("ملاحظة اختيارية", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("التاريخ والوقت") {
                    DatePicker(
                        "التاريخ والوقت",
                        selection: $selectedDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.graphical)

                    HStack(spacing: 8) {
                        quickPresetButton("اليوم +1س") {
                            selectedDate = Date().addingTimeInterval(3600)
                        }
                        quickPresetButton("غداً 9ص") {
                            let cal = Calendar.current
                            let tomorrow = cal.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                            selectedDate = cal.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) ?? tomorrow
                        }
                        quickPresetButton("بعد أسبوع") {
                            selectedDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                        }
                    }
                    .buttonStyle(.bordered)
                }

                Section("خيارات إضافية") {
                    Picker("التكرار", selection: $repeatRule) {
                        ForEach(RepeatRule.allCases) { rule in
                            Text(rule.label).tag(rule)
                        }
                    }

                    Picker("التصنيف", selection: $category) {
                        ForEach(AlarmCategory.allCases) { cat in
                            Label(cat.label, systemImage: cat.systemImage).tag(cat)
                        }
                    }

                    Picker("مدة الغفوة", selection: $snoozeMinutes) {
                        ForEach(snoozeOptions, id: \.self) { min in
                            Text("\(min) دقائق").tag(min)
                        }
                    }
                }
            }
            .navigationTitle(initialAlarm == nil ? "منبه جديد" : "تعديل المنبه")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("إلغاء") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ") { saveTapped() }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("اختر وقتاً في المستقبل", isPresented: $showPastDateAlert) {
                Button("حسناً", role: .cancel) {}
            } message: {
                Text("لا يمكن حفظ منبه لمرة واحدة في تاريخ أو وقت قد مضى.")
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private func quickPresetButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(label, action: action)
            .font(.caption)
            .frame(maxWidth: .infinity)
    }

    private func saveTapped() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }

        if repeatRule == .none && selectedDate <= Date() {
            showPastDateAlert = true
            return
        }

        let item = AlarmItem(
            id: initialAlarm?.id ?? UUID(),
            title: trimmedTitle,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            date: selectedDate,
            repeatRule: repeatRule,
            category: category,
            snoozeMinutes: snoozeMinutes,
            isEnabled: true,
            createdAt: initialAlarm?.createdAt ?? Date()
        )
        onSave(item)
        dismiss()
    }
}
