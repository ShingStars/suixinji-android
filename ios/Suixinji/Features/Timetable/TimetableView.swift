import SwiftUI
import UniformTypeIdentifiers
import SuixinjiCore

struct TimetableView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTermID: String?
    @State private var week = 1
    @State private var showTermEditor = false
    @State private var showCourseEditor = false
    @State private var editingCourse: Course?
    @State private var showImporter = false
    @State private var showHTMLImporter = false
    @State private var message: String?

    private var terms: [Term] { store.data.terms }

    private var term: Term? {
        terms.first { $0.id == selectedTermID } ?? terms.first
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if let term {
                    header(term)
                    weekSelector(term)
                    TimetableGrid(
                        term: term,
                        week: week,
                        courses: store.courses(in: term.id),
                        onTap: { course in
                            editingCourse = course
                            showCourseEditor = true
                        }
                    )
                } else {
                    Spacer()
                    PlaceholderCard(
                        icon: "graduationcap",
                        title: "还没有学期",
                        message: "先建立一个学期，再添加课程或导入 CSV。"
                    )
                    Button("新建学期") { showTermEditor = true }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.horizontal, 40)
                        .accessibilityIdentifier("term.new")
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .background(Theme.paper)
            .navigationTitle("课程表")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        Button {
                            showTermEditor = true
                        } label: {
                            Label("新建学期", systemImage: "plus")
                        }
                        if let term {
                            Button {
                                editingCourse = nil
                                showCourseEditor = true
                            } label: {
                                Label("添加课程", systemImage: "book")
                            }
                            Button {
                                showImporter = true
                            } label: {
                                Label("导入 CSV", systemImage: "square.and.arrow.down")
                            }
                            Button {
                                showHTMLImporter = true
                            } label: {
                                Label("导入 HTML", systemImage: "safari")
                            }
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityIdentifier("timetable.add")
                }
            }
            .alert("提示", isPresented: messageBinding) {
                Button("好", role: .cancel) { message = nil }
            } message: {
                Text(message ?? "")
            }
            .sheet(isPresented: $showTermEditor) {
                TermEditorView { saved in
                    selectedTermID = saved.id
                    week = currentWeek(for: saved)
                }
            }
            .sheet(isPresented: $showCourseEditor) {
                if let term {
                    CourseEditorView(term: term, course: editingCourse)
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.commaSeparatedText, .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result)
            }
            .fileImporter(
                isPresented: $showHTMLImporter,
                allowedContentTypes: [.html, .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleHTMLImport(result)
            }
            .onAppear(perform: prepare)
        }
    }

    private func header(_ term: Term) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Menu {
                ForEach(terms) { item in
                    Button {
                        selectedTermID = item.id
                        week = currentWeek(for: item)
                    } label: {
                        if item.id == term.id {
                            Label(item.title, systemImage: "checkmark")
                        } else {
                            Text(item.title)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(term.title)
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.ink)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.secondary)
                }
            }

            Text("\(term.weeks) 周")
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondary)

            Spacer()

            Button {
                editingCourse = nil
                showCourseEditor = true
            } label: {
                Label("加课", systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.sageDark)
            .accessibilityIdentifier("timetable.addCourse")
        }
    }

    private func weekSelector(_ term: Term) -> some View {
        HStack(spacing: 14) {
            Button {
                week = max(1, week - 1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(week <= 1)

            Text("第 \(week) 周")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(minWidth: 60)

            Button {
                week = min(term.weeks, week + 1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(week >= term.weeks)

            Spacer()

            Button("本周") {
                week = currentWeek(for: term)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.sage)
        }
        .foregroundStyle(Theme.secondary)
        .padding(.horizontal, 4)
    }

    private func prepare() {
        guard let first = terms.first else { return }
        if selectedTermID == nil || !terms.contains(where: { $0.id == selectedTermID }) {
            selectedTermID = first.id
            week = currentWeek(for: first)
        }
    }

    private func currentWeek(for term: Term) -> Int {
        min(max(1, Rules.termWeek(term, on: .today())), max(1, term.weeks))
    }

    private var messageBinding: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            message = "读取文件失败：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                guard let text = String(data: data, encoding: .utf8) else {
                    message = "CSV 需要用 UTF-8 编码保存。"
                    return
                }
                let rows = try CourseCSV.parse(text)
                importRows(rows)
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func handleHTMLImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            message = "读取文件失败：\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessing = url.startAccessingSecurityScopedResource()
            defer {
                if accessing { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                guard let text = String(data: data, encoding: .utf8) else {
                    message = "HTML 需要用 UTF-8 编码保存。"
                    return
                }
                let rows = try HTMLCourseImport.parse(text)
                guard !rows.isEmpty else {
                    message = "没有识别到课程，请确认表格包含课程、星期和节次。"
                    return
                }
                importRows(rows)
            } catch {
                message = error.localizedDescription
            }
        }
    }

    private func importRows(_ rows: [CourseCSVRow]) {        guard let term else { return }
        var added = 0
        var skipped = 0

        for row in rows {
            let weeks = row.weeks.isEmpty
                ? Array(1...max(1, term.weeks))
                : row.weeks.filter { $0 <= term.weeks }
            guard !weeks.isEmpty else {
                skipped += 1
                continue
            }

            let duplicate = store.data.courses.contains { course in
                course.termId == term.id
                    && course.title == row.title
                    && course.weekday == row.weekday
                    && course.fromSlot == row.fromSlot
                    && course.toSlot == row.toSlot
                    && Set(course.weeks) == Set(weeks)
            }
            if duplicate {
                skipped += 1
                continue
            }

            store.upsertCourse(
                Course(
                    termId: term.id,
                    title: row.title,
                    teacher: row.teacher,
                    room: row.room,
                    weekday: row.weekday,
                    fromSlot: row.fromSlot,
                    toSlot: row.toSlot,
                    weeks: weeks,
                    color: (added % 4) + 1
                )
            )
            added += 1
        }

        message = skipped == 0
            ? "已导入 \(added) 门课程。"
            : "已导入 \(added) 门课程，跳过 \(skipped) 行重复或空周次。"
    }
}

private struct TimetableGrid: View {
    let term: Term
    let week: Int
    let courses: [Course]
    let onTap: (Course) -> Void

    private let slotHeight: CGFloat = 58
    private let columnWidth: CGFloat = 44
    private let names = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        ScrollView([.horizontal, .vertical]) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Color.clear.frame(width: 46, height: 30)
                    ForEach(names.indices, id: \.self) { index in
                        Text("周\(names[index])")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.secondary)
                            .frame(width: columnWidth, height: 30)
                    }
                }

                HStack(alignment: .top, spacing: 0) {
                    VStack(spacing: 0) {
                        ForEach(term.slots.indices, id: \.self) { index in
                            let slot = term.slots[index]
                            VStack(spacing: 1) {
                                Text(slot.start)
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundStyle(Theme.secondary)
                                Text(slot.end)
                                    .font(.system(size: 8))
                                    .foregroundStyle(Theme.secondary.opacity(0.7))
                            }
                            .frame(width: 46, height: slotHeight)
                        }
                    }

                    ForEach(1...7, id: \.self) { weekday in
                        dayColumn(weekday)
                    }
                }
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line.opacity(0.7), lineWidth: 1)
        )
    }

    private func dayColumn(_ weekday: Int) -> some View {
        let dayCourses = courses
            .filter { $0.weekday == weekday }
            .filter { $0.weeks.isEmpty || $0.weeks.contains(week) }

        return ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(Array(term.slots.enumerated()), id: \.offset) { index, _ in
                    Rectangle()
                        .fill(index % 2 == 0 ? Color.clear : Theme.paper.opacity(0.35))
                        .frame(width: columnWidth, height: slotHeight)
                        .overlay(
                            Rectangle()
                                .stroke(Theme.line.opacity(0.55), lineWidth: 0.5)
                        )
                }
            }

            ForEach(dayCourses) { course in
                CourseBlock(
                    course: course,
                    width: columnWidth - 8,
                    height: CGFloat(course.toSlot - course.fromSlot + 1) * slotHeight - 6,
                    onTap: { onTap(course) }
                )
                .offset(
                    x: 4,
                    y: CGFloat(course.fromSlot - 1) * slotHeight + 3
                )
            }
        }
        .frame(width: columnWidth, alignment: .topLeading)
    }
}

private struct CourseBlock: View {
    let course: Course
    let width: CGFloat
    let height: CGFloat
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 2) {
                Text(course.title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                if !course.room.isEmpty {
                    Text(course.room)
                        .font(.system(size: 8))
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(1)
                }
            }
            .frame(width: width - 10, height: height - 10, alignment: .topLeading)
            .padding(5)
            .background(
                agendaColor(course.color).opacity(0.22),
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(agendaColor(course.color).opacity(0.55), lineWidth: 0.8)
            )
        }
        .buttonStyle(.plain)
    }
}

struct TermEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let onSaved: (Term) -> Void

    @State private var title = "新学期"
    @State private var startDate = Date()
    @State private var weeks = 20

    var body: some View {
        NavigationStack {
            Form {
                Section("学期信息") {
                    TextField("学期名称", text: $title)
                        .accessibilityIdentifier("term.title")
                    DatePicker("开学日期", selection: $startDate, displayedComponents: .date)
                    Stepper("教学周数 \(weeks) 周", value: $weeks, in: 1...30)
                }
                Section {
                    Text("默认使用 8 节课，时间为 08:00–17:40。")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }
            }
            .navigationTitle("新建学期")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .accessibilityIdentifier("term.save")
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let term = Term(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            startDate: DateBridge.day(startDate).iso,
            weeks: weeks
        )
        store.upsertTerm(term)
        onSaved(term)
        dismiss()
    }
}

struct CourseEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let term: Term
    let original: Course?

    @State private var title: String
    @State private var teacher: String
    @State private var room: String
    @State private var weekday: Int
    @State private var fromSlot: Int
    @State private var toSlot: Int
    @State private var weeks: Set<Int>
    @State private var color: Int
    @State private var message: String?

    init(term: Term, course: Course?) {
        self.term = term
        self.original = course
        _title = State(initialValue: course?.title ?? "")
        _teacher = State(initialValue: course?.teacher ?? "")
        _room = State(initialValue: course?.room ?? "")
        _weekday = State(initialValue: course?.weekday ?? 1)
        _fromSlot = State(initialValue: course?.fromSlot ?? 1)
        _toSlot = State(initialValue: course?.toSlot ?? 2)
        let savedWeeks = course?.weeks ?? []
        _weeks = State(
            initialValue: Set(savedWeeks.isEmpty ? Array(1...max(1, term.weeks)) : savedWeeks)
        )
        _color = State(initialValue: course?.color ?? 1)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("课程") {
                    TextField("课程名称", text: $title)
                        .accessibilityIdentifier("course.title")
                    TextField("教师", text: $teacher)
                    TextField("教室", text: $room)
                        .accessibilityIdentifier("course.room")
                }

                Section("时间") {
                    Picker("星期", selection: $weekday) {
                        ForEach(1...7, id: \.self) { value in
                            Text("周\(["一", "二", "三", "四", "五", "六", "日"][value - 1])")
                                .tag(value)
                        }
                    }
                    Stepper("开始节 \(fromSlot)", value: $fromSlot, in: 1...term.slots.count)
                    Stepper("结束节 \(toSlot)", value: $toSlot, in: fromSlot...term.slots.count)
                }
                .onChange(of: fromSlot) { _, newValue in
                    if toSlot < newValue {
                        toSlot = newValue
                    }
                }

                Section("周次") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(1...term.weeks, id: \.self) { value in
                                Button {
                                    if weeks.contains(value) {
                                        weeks.remove(value)
                                    } else {
                                        weeks.insert(value)
                                    }
                                } label: {
                                    Text("\(value)")
                                        .font(.system(size: 12, weight: .semibold))
                                        .frame(width: 30, height: 30)
                                        .foregroundStyle(weeks.contains(value) ? .white : Theme.ink)
                                        .background(
                                            weeks.contains(value) ? Theme.sage : Theme.paper,
                                            in: Circle()
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 3)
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

                if original != nil {
                    Section {
                        Button("删除这门课程", role: .destructive) {
                            if let original {
                                store.deleteCourse(original)
                            }
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(original == nil ? "添加课程" : "编辑课程")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .accessibilityIdentifier("course.save")
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("提示", isPresented: messageBinding) {
                Button("好", role: .cancel) { message = nil }
            } message: {
                Text(message ?? "")
            }
        }
    }

    private var messageBinding: Binding<Bool> {
        Binding(
            get: { message != nil },
            set: { if !$0 { message = nil } }
        )
    }

    private func save() {
        guard !weeks.isEmpty else {
            message = "至少选择一个教学周。"
            return
        }
        guard fromSlot <= toSlot else {
            message = "结束节不能早于开始节。"
            return
        }

        var course = original ?? Course(termId: term.id)
        course.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        course.teacher = teacher.trimmingCharacters(in: .whitespacesAndNewlines)
        course.room = room.trimmingCharacters(in: .whitespacesAndNewlines)
        course.weekday = weekday
        course.fromSlot = fromSlot
        course.toSlot = toSlot
        course.weeks = weeks.sorted()
        course.color = color
        store.upsertCourse(course)
        dismiss()
    }
}
