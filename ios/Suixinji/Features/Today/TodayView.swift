import SwiftUI
import SuixinjiCore

struct TodayView: View {
    private let today = Day.today()

    var body: some View {
        ScreenScaffold(
            eyebrow: "随心记 · 给生活一点留白",
            title: "今天，慢慢来",
            tab: .today
        ) {
            DateCard(day: today)

            HStack(spacing: 12) {
                QuickActionButton(
                    icon: "checkmark.circle",
                    title: "添日程",
                    identifier: "today.action.event"
                )
                QuickActionButton(
                    icon: "square.and.pencil",
                    title: "写日记",
                    identifier: "today.action.diary"
                )
                QuickActionButton(
                    icon: "checkmark.seal",
                    title: "去打卡",
                    identifier: "today.action.habit"
                )
            }

            SectionTitle(title: "今天的安排", subtitle: "0 件已完成 · 0 节课程")

            PlaceholderCard(
                icon: "calendar.badge.checkmark",
                title: "今天还很宽敞",
                message: "记下一件想做的事，让生活更从容。"
            )
        }
    }
}

private struct DateCard: View {
    let day: Day

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(day.monthTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.sageDark)

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(day.day)")
                        .font(.system(size: 64, weight: .light, design: .serif))
                        .foregroundStyle(Theme.ink)
                        .minimumScaleFactor(0.8)
                    Text("星期\(day.weekdayName)")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                }

                Text("今天，也给自己留一点空白")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.secondary)
            }

            Spacer(minLength: 8)

            VStack(spacing: 8) {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(Theme.sage)
                Text("留心每个日常")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sageDark)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(20)
        .background(
            Theme.sageSoft.opacity(0.75),
            in: RoundedRectangle(cornerRadius: 26, style: .continuous)
        )
    }
}
