import SwiftUI
import SuixinjiCore

struct CalendarView: View {
    private let today = Day.today()

    var body: some View {
        ScreenScaffold(
            eyebrow: "有序的日子，也有自由",
            title: "日历",
            tab: .calendar
        ) {
            MonthGridCard(month: today)
            SearchBarPlaceholder()
            PlaceholderCard(
                icon: "graduationcap",
                title: "课程表即将接入",
                message: "下一步会补齐月/周视图、日程和课程。"
            )
        }
    }
}

private struct MonthGridCard: View {
    let month: Day

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let weekdaySymbols = ["一", "二", "三", "四", "五", "六", "日"]

    private var grid: [Day?] {
        month.monthGrid()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(month.monthTitle)
                    .font(.system(size: 22, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("今天")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.sage)
            }

            HStack(spacing: 4) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(grid.indices, id: \.self) { index in
                    if let day = grid[index] {
                        Text("\(day.day)")
                            .font(.system(size: 14, weight: day.isToday ? .semibold : .regular))
                            .foregroundStyle(day.isToday ? Theme.sageDark : Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .background {
                                if day.isToday {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(Theme.sageSoft)
                                }
                            }
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity, minHeight: 34)
                    }
                }
            }
        }
        .cardStyle()
    }
}
