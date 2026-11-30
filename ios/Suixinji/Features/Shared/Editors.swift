import SwiftUI
import PhotosUI
import UIKit
import SuixinjiCore

enum DateBridge {
    static var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = .current
        return value
    }

    static func date(_ day: Day, time: String = "09:00") -> Date {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        let hour = parts.count == 2 ? parts[0] : 9
        let minute = parts.count == 2 ? parts[1] : 0
        return calendar.date(
            from: DateComponents(
                year: day.year,
                month: day.month,
                day: day.day,
                hour: hour,
                minute: minute
            )
        ) ?? Date()
    }

    static func day(_ date: Date) -> Day {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return Day(
            year: components.year ?? 2000,
            month: components.month ?? 1,
            day: components.day ?? 1
        ) ?? Day.today()
    }

    static func time(_ date: Date) -> String {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }
}

struct EventEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let original: Event?

    @State private var title: String
    @State private var note: String
    @State private var date: Date
    @State private var start: Date
    @State private var end: Date
    @State private var allDay: Bool
    @State private var category: String
    @State private var color: Int
    @State private var repeatRule: Repeat
    @State private var weekdays: Set<Int>
    @State private var hasRepeatUntil: Bool
    @State private var repeatUntil: Date
    @State private var reminder: Int
    @State private var alertMessage: String?

    init(event: Event?, date selectedDate: Day) {
        self.original = event
        let day = event.flatMap { Day(iso: $0.date) } ?? selectedDate
        let startTime = event?.start ?? "09:00"
        let startDate = DateBridge.date(day, time: startTime)
        let endDate = event.map { DateBridge.date(day, time: $0.end) }
            ?? startDate.addingTimeInterval(3600)

        _title = State(initialValue: event?.title ?? "")
        _note = State(initialValue: event?.note ?? "")
        _date = State(initialValue: startDate)
        _start = State(initialValue: startDate)
        _end = State(initialValue: endDate)
        _allDay = State(initialValue: event?.allDay ?? false)
        _category = State(initialValue: event?.category ?? "生活")
        _color = State(initialValue: event?.color ?? 0)
        _repeatRule = State(initialValue: event?.repeatRule ?? .never)
        _weekdays = State(initialValue: Set(event?.weekdays ?? []))
        _hasRepeatUntil = State(initialValue: event?.repeatUntil != nil)
        _repeatUntil = State(
            initialValue: event?.repeatUntil.flatMap { Day(iso: $0) }
                .map { DateBridge.date($0) }
                ?? Calendar.current.date(byAdding: .month, value: 1, to: startDate)
                ?? startDate
        )
        _reminder = State(initialValue: event?.reminder ?? 10)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("日程标题", text: $title)
                        .accessibilityIdentifier("event.title")
                    TextField("分类，例如：学习 / 生活", text: $category)
                }

                Section("时间") {
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    Toggle("全天", isOn: $allDay)
                    if !allDay {
                        DatePicker("开始", selection: $start, displayedComponents: .hourAndMinute)
                        DatePicker("结束", selection: $end, displayedComponents: .hourAndMinute)
                    }
                }

                Section("重复") {
                    Picker("重复方式", selection: $repeatRule) {
                        ForEach(Repeat.allCases, id: \.self) { rule in
                            Text(repeatName(rule)).tag(rule)
                        }
                    }

                    if repeatRule == .weekly {
                        WeekdayPicker(selection: $weekdays)
                    }

                    if repeatRule != .never {
                        Toggle("设置结束日期", isOn: $hasRepeatUntil)
                        if hasRepeatUntil {
                            DatePicker(
                                "重复至",
                                selection: $repeatUntil,
                                displayedComponents: .date
                            )
                        }
                    }
                }

                Section("提醒") {
                    Picker("提前提醒", selection: $reminder) {
                        Text("不提醒").tag(-1)
                        Text("准时").tag(0)
                        Text("提前 5 分钟").tag(5)
                        Text("提前 10 分钟").tag(10)
                        Text("提前 30 分钟").tag(30)
                        Text("提前 1 小时").tag(60)
                    }
                }

                Section("颜色") {
                    Picker("颜色", selection: $color) {
                        ForEach(0..<5, id: \.self) { index in
                            Text(colorName(index)).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("备注") {
                    TextEditor(text: $note)
                        .frame(minHeight: 90)
                }
            }
            .navigationTitle(original == nil ? "新建日程" : "编辑日程")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .accessibilityIdentifier("event.save")
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("提示", isPresented: alertBinding) {
                Button("好", role: .cancel) { alertMessage = nil }
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private var alertBinding: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func save() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            alertMessage = "请填写日程标题。"
            return
        }

        let startTime = DateBridge.time(start)
        let endTime = DateBridge.time(end)
        if !allDay {
            guard let startMinutes = Clock.minutes(startTime),
                  let endMinutes = Clock.minutes(endTime),
                  endMinutes > startMinutes else {
                alertMessage = "结束时间需要晚于开始时间。"
                return
            }
        }

        if repeatRule == .weekly && weekdays.isEmpty {
            weekdays = [DateBridge.day(date).weekday]
        }

        var event = original ?? Event()
        event.title = cleanTitle
        event.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        event.date = DateBridge.day(date).iso
        event.start = startTime
        event.end = endTime
        event.allDay = allDay
        event.category = category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "生活" : category.trimmingCharacters(in: .whitespacesAndNewlines)
        event.color = color
        event.repeatRule = repeatRule
        event.weekdays = repeatRule == .weekly ? weekdays.sorted() : []
        event.repeatUntil = repeatRule != .never && hasRepeatUntil
            ? DateBridge.day(repeatUntil).iso : nil
        event.reminder = reminder

        store.upsertEvent(event)
        dismiss()
    }

    private func repeatName(_ rule: Repeat) -> String {
        switch rule {
        case .never: return "不重复"
        case .daily: return "每天"
        case .weekly: return "每周"
        case .monthly: return "每月"
        case .weekdays: return "工作日"
        }
    }

    private func colorName(_ index: Int) -> String {
        ["绿", "橙", "蓝", "紫", "红"][index % 5]
    }
}

struct WeekdayPicker: View {
    @Binding var selection: Set<Int>

    private let names = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...7, id: \.self) { weekday in
                Button {
                    if selection.contains(weekday) {
                        selection.remove(weekday)
                    } else {
                        selection.insert(weekday)
                    }
                } label: {
                    Text(names[weekday - 1])
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .foregroundStyle(
                            selection.contains(weekday) ? Color.white : Theme.ink
                        )
                        .background(
                            selection.contains(weekday) ? Theme.sage : Theme.paper,
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct DiaryEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let original: Diary?

    @State private var date: Date
    @State private var title: String
    @State private var bodyText: String
    @State private var mood: String
    @State private var tags: String
    @State private var images: [String]
    @State private var pickerItems: [PhotosPickerItem] = []

    init(diary: Diary?, date selectedDate: Day) {
        self.original = diary
        let day = diary.flatMap { Day(iso: $0.date) } ?? selectedDate
        _date = State(initialValue: DateBridge.date(day))
        _title = State(initialValue: diary?.title ?? "")
        _bodyText = State(initialValue: diary?.body ?? "")
        _mood = State(initialValue: diary?.mood ?? "平静")
        _tags = State(initialValue: diary?.tags ?? "")
        _images = State(initialValue: diary?.images ?? [])
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("日期", selection: $date, displayedComponents: .date)
                    TextField("标题（可以留空）", text: $title)
                        .accessibilityIdentifier("diary.title")
                }

                Section("心情") {
                    Picker("心情", selection: $mood) {
                        ForEach(["平静", "开心", "疲惫", "低落", "期待"], id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("正文") {
                    TextEditor(text: $bodyText)
                        .frame(minHeight: 220)
                        .accessibilityIdentifier("diary.body")
                }

                Section("标签") {
                    TextField("用逗号分隔，例如：散步, 读书", text: $tags)
                }

                Section("照片") {
                    if !images.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(images, id: \.self) { name in
                                    imageThumbnail(name)
                                }
                            }
                        }
                    }

                    PhotosPicker(
                        selection: $pickerItems,
                        maxSelectionCount: 4,
                        matching: .images
                    ) {
                        Label("添加照片", systemImage: "photo.badge.plus")
                    }
                }
            }
            .navigationTitle(original == nil ? "写日记" : "编辑日记")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .accessibilityIdentifier("diary.save")
                        .disabled(
                            bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                && title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        )
                }
            }
            .onChange(of: pickerItems) { _, items in
                guard !items.isEmpty else { return }
                Task {
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let name = try? store.importImage(data) {
                            images.append(name)
                        }
                    }
                    pickerItems = []
                }
            }
        }
    }

    @ViewBuilder
    private func imageThumbnail(_ name: String) -> some View {
        if let data = store.imageData(for: name), let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 68, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    Button {
                        images.removeAll { $0 == name }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(.white, Theme.ink.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                    .offset(x: 4, y: -4)
                }
        }
    }

    private func save() {
        var diary = original ?? Diary()
        diary.date = DateBridge.day(date).iso
        diary.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        diary.body = bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
        diary.mood = mood
        diary.tags = tags.trimmingCharacters(in: .whitespacesAndNewlines)
        diary.images = images
        store.upsertDiary(diary)
        dismiss()
    }
}

struct HabitEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private let original: Habit?

    @State private var title: String
    @State private var numeric: Bool
    @State private var target: Double
    @State private var unit: String
    @State private var frequency: HabitFrequency
    @State private var weekdays: Set<Int>
    @State private var weeklyTarget: Int
    @State private var hasReminder: Bool
    @State private var reminderDate: Date
    @State private var color: Int

    init(habit: Habit?) {
        self.original = habit
        _title = State(initialValue: habit?.title ?? "")
        _numeric = State(initialValue: habit?.numeric ?? false)
        _target = State(initialValue: habit?.target ?? 1)
        _unit = State(initialValue: habit?.unit ?? "次")
        _frequency = State(initialValue: habit?.frequency ?? .daily)
        _weekdays = State(initialValue: Set(habit?.weekdays ?? [1, 2, 3, 4, 5]))
        _weeklyTarget = State(initialValue: habit?.weeklyTarget ?? 3)
        _hasReminder = State(initialValue: habit?.reminderTime != nil)
        _reminderDate = State(
            initialValue: DateBridge.date(
                Day.today(),
                time: habit?.reminderTime ?? "08:00"
            )
        )
        _color = State(initialValue: habit?.color ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("习惯名称，例如：喝八杯水", text: $title)
                        .accessibilityIdentifier("habit.title")
                    Toggle("记录数值", isOn: $numeric)
                    if numeric {
                        HStack {
                            TextField("目标", value: $target, format: .number)
                                .keyboardType(.decimalPad)
                            TextField("单位", text: $unit)
                                .frame(width: 60)
                        }
                    }
                }

                Section("频率") {
                    Picker("频率", selection: $frequency) {
                        Text("每天").tag(HabitFrequency.daily)
                        Text("按星期").tag(HabitFrequency.weekdays)
                        Text("每周完成").tag(HabitFrequency.weekly)
                    }

                    if frequency == .weekdays {
                        WeekdayPicker(selection: $weekdays)
                    }
                    if frequency == .weekly {
                        Stepper("每周目标 \(weeklyTarget) 天", value: $weeklyTarget, in: 1...7)
                    }
                }

                Section("提醒") {
                    Toggle("每天提醒", isOn: $hasReminder)
                    if hasReminder {
                        DatePicker(
                            "提醒时间",
                            selection: $reminderDate,
                            displayedComponents: .hourAndMinute
                        )
                    }
                }

                Section("颜色") {
                    Picker("颜色", selection: $color) {
                        ForEach(0..<5, id: \.self) { index in
                            Text(["绿", "橙", "蓝", "紫", "红"][index]).tag(index)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle(original == nil ? "新建习惯" : "编辑习惯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .accessibilityIdentifier("habit.save")
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        var habit = original ?? Habit()
        habit.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        habit.numeric = numeric
        habit.target = max(1, target)
        habit.unit = unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "次" : unit
        habit.frequency = frequency
        habit.weekdays = frequency == .weekdays
            ? weekdays.sorted() : Array(1...7)
        habit.weeklyTarget = weeklyTarget
        habit.reminderTime = hasReminder ? DateBridge.time(reminderDate) : nil
        habit.color = color
        if original == nil {
            habit.createdDate = Day.today().iso
        }
        store.upsertHabit(habit)
        dismiss()
    }
}
