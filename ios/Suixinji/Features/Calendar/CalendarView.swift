import SwiftUI
import SuixinjiCore

private enum CalendarSheet: Identifiable {
    case event(Event?)
    case timetable

    var id: String {
        switch self {
        case .event(let event): return "event-\(event?.id ?? "new")"
        case .timetable: return "timetable"
        }
    }
}

struct CalendarView: View {
    @EnvironmentObject private var store: AppStore

    @State private var selected: Day = .today()
    @State private var month: Day = Day.today().firstDayOfMonth()
    @State private var mode: CalendarMode = .month
    @State private var query = ""
    @State private var sheet: CalendarSheet?

    private var agenda: [AgendaItem] { store.agenda(on: selected) }

    private var searchResults: [Event] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return [] }
        return store.data.events
            .filter {
                $0.title.localizedCaseInsensitiveContains(keyword)
                    || $0.note.localizedCaseInsensitiveContains(keyword)
            }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        ScreenScaffold(
            eyebrow: "有序的日子，也有自由",
            title: "日历",
            tab: .calendar
        ) {
            HStack(spacing: 8) {
                Picker("视图", selection: $mode) {
                    Text("月视图").tag(CalendarMode.month)
                    Text("周视图").tag(CalendarMode.week)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 220)

                Spacer()

                Button {
                    sheet = .timetable
                } label: {
                    Label("课程表", systemImage: "graduationcap")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.sageDark)
                }
                .accessibilityIdentifier("calendar.timetable")
            }

            if mode == .month {
                monthHeader
                MonthGridCard(month: month, selection: $selected)
            } else {
                weekHeader
                WeekStrip(selection: $selected)
            }

            SearchField(text: $query)

            if !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                searchSection
            } else {
                selectedHeader
                agendaSection
            }
        }
        .sheet(item: $sheet) { route in
            switch route {
            case .event(let event):
                EventEditorView(event: event, date: selected)
            case .timetable:
                TimetableView()
            }
        }
        .onChange(of: selected) { _, newValue in
            if mode == .month {
                month = newValue.firstDayOfMonth()
            }
        }
    }

    private var monthHeader: some View {
        HStack {
            Text(month.monthTitle)
                .font(.system(size: 23, weight: .bold, design: .serif))
                .foregroundStyle(Theme.ink)

            Spacer()

            Button("今天") {
                selected = .today()
                month = Day.today().firstDayOfMonth()
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.sage)

            Button {
                shiftMonth(-1)
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityIdentifier("calendar.previousMonth")

            Button {
                shiftMonth(1)
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityIdentifier("calendar.nextMonth")
        }
        .foregroundStyle(Theme.secondary)
    }

    private var weekHeader: some View {
        HStack {
            Text("\(selected.startOfWeek().monthTitle) · 第 \(weekNumber) 周")
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundStyle(Theme.ink)
            Spacer()
            Button("本周") {
                selected = .today()
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.sage)
        }
    }

    private var selectedHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("\(selected.month)月\(selected.day)日")
                .font(.system(size: 20, weight: .bold, design: .serif))
                .foregroundStyle(Theme.ink)
            Text("· 周\(selected.weekdayName)")
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondary)
            Spacer()
            Button {
                sheet = .event(nil)
            } label: {
                Label("添加", systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.sageDark)
        }
    }

    private var agendaSection: some View {
        VStack(spacing: 10) {
            if agenda.isEmpty {
                PlaceholderCard(
                    icon: "calendar",
                    title: "这一天还很空",
                    message: "添加一件想做的事，或者去课程表看看。"
                )
            } else {
                ForEach(agenda) { item in
                    AgendaRow(
                        item: item,
                        onToggle: { store.toggleComplete(item) },
                        onEdit: item.event.map { event in
                            { sheet = .event(event) }
                        }
                    )
                }
            }
        }
    }

    private var searchSection: some View {
        VStack(spacing: 10) {
            if searchResults.isEmpty {
                PlaceholderCard(
                    icon: "magnifyingglass",
                    title: "没有找到",
                    message: "换一个关键词试试。"
                )
            } else {
                ForEach(searchResults) { event in
                    Button {
                        sheet = .event(event)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(event.title)
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Theme.ink)
                                Text(event.date)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.secondary)
                        }
                        .padding(14)
                        .background(
                            Theme.card,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var weekNumber: Int {
        let week = selected.startOfWeek()
        let yearStart = Day(year: week.year, month: 1, day: 1) ?? week
        return (yearStart.startOfWeek().days(until: week) / 7) + 1
    }

    private func shiftMonth(_ delta: Int) {
        var newMonth = month.month + delta
        var newYear = month.year
        if newMonth < 1 {
            newMonth = 12
            newYear -= 1
        } else if newMonth > 12 {
            newMonth = 1
            newYear += 1
        }
        guard let first = Day(year: newYear, month: newMonth, day: 1) else { return }
        month = first
        selected = first
    }
}

private enum CalendarMode {
    case month
    case week
}

private struct SearchField: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.secondary)
            TextField("搜索日程或课程", text: $text)
                .font(.system(size: 15))
                .textInputAutocapitalization(.never)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line.opacity(0.8), lineWidth: 1)
        )
    }
}

private struct MonthGridCard: View {
    @EnvironmentObject private var store: AppStore
    let month: Day
    @Binding var selection: Day

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)
    private let weekdaySymbols = ["一", "二", "三", "四", "五", "六", "日"]

    private var grid: [Day?] { month.monthGrid() }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 3) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(grid.indices, id: \.self) { index in
                    if let day = grid[index] {
                        dayCell(day)
                    } else {
                        Color.clear.frame(minHeight: 48)
                    }
                }
            }
        }
        .cardStyle(padding: 14)
    }

    private func dayCell(_ day: Day) -> some View {
        let kinds = Set(store.agenda(on: day).map(\.kind))
        let isSelected = day == selection
        return Button {
            selection = day
        } label: {
            VStack(spacing: 3) {
                Text("\(day.day)")
                    .font(.system(size: 14, weight: isSelected || day.isToday ? .semibold : .regular))
                    .foregroundStyle(
                        isSelected ? Theme.sageDark
                            : (day.isToday ? Theme.sage : Theme.ink)
                    )
                HStack(spacing: 2) {
                    if kinds.contains("event") {
                        Circle().fill(Theme.sage).frame(width: 4, height: 4)
                    }
                    if kinds.contains("course") {
                        Circle().fill(Theme.peachDeep).frame(width: 4, height: 4)
                    }
                }
                .frame(height: 4)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.sageSoft)
                } else if day.isToday {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.sage.opacity(0.5), lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private struct WeekStrip: View {
    @Binding var selection: Day

    private var days: [Day] {
        let start = selection.startOfWeek()
        return (0..<7).map { start.adding(days: $0) }
    }

    var body: some View {
        HStack(spacing: 5) {
            ForEach(days, id: \.self) { day in
                Button {
                    selection = day
                } label: {
                    VStack(spacing: 5) {
                        Text("\(day.day)")
                            .font(.system(size: 16, weight: .semibold))
                        Text(day.weekdayName)
                            .font(.system(size: 10))
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(day == selection ? Theme.sageDark : Theme.ink)
                    .background {
                        if day == selection {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Theme.sageSoft)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle(padding: 10)
    }
}
