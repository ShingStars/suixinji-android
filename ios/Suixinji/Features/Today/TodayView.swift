import SwiftUI
import SuixinjiCore

private enum TodaySheet: Identifiable {
    case event(Event?)
    case diary(Diary?)
    case habit(Habit?)

    var id: String {
        switch self {
        case .event(let event): return "event-\(event?.id ?? "new")"
        case .diary(let diary): return "diary-\(diary?.id ?? "new")"
        case .habit(let habit): return "habit-\(habit?.id ?? "new")"
        }
    }
}

struct TodayView: View {
    @EnvironmentObject private var store: AppStore
    let onOpenFocus: () -> Void

    @State private var sheet: TodaySheet?
    private let today = Day.today()

    private var agenda: [AgendaItem] { store.agenda(on: today) }
    private var completedCount: Int { agenda.filter(\.complete).count }
    private var courseCount: Int { agenda.filter { $0.kind == "course" }.count }
    private var dueHabits: [Habit] {
        store.data.habits.filter {
            Rules.habitDue($0, on: today) && !Rules.done($0, on: today, logs: store.data.habitLogs)
        }
    }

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
                ) {
                    sheet = .event(nil)
                }
                QuickActionButton(
                    icon: "square.and.pencil",
                    title: "写日记",
                    identifier: "today.action.diary"
                ) {
                    sheet = .diary(nil)
                }
                QuickActionButton(
                    icon: "checkmark.seal",
                    title: "去打卡",
                    identifier: "today.action.habit"
                ) {
                    sheet = .habit(nil)
                }
            }

            FocusSummaryCard(
                timer: store.data.activeTimer,
                elapsedMillis: store.elapsedMillis,
                todaySeconds: store.focusSeconds(on: today, mode: "专注"),
                action: onOpenFocus
            )

            SectionTitle(
                title: "今天的安排",
                subtitle: "\(completedCount) 件已完成 · \(courseCount) 节课程"
            )

            if agenda.isEmpty {
                PlaceholderCard(
                    icon: "calendar.badge.checkmark",
                    title: "今天还很宽敞",
                    message: "记下一件想做的事，让生活更从容。"
                )
                Button("安排一下") { sheet = .event(nil) }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.sageDark)
                    .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 10) {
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

            if !dueHabits.isEmpty {
                SectionTitle(title: "待打卡", subtitle: "轻轻完成就好")
                VStack(spacing: 10) {
                    ForEach(dueHabits) { habit in
                        HabitTodayRow(
                            habit: habit,
                            done: Rules.done(habit, on: today, logs: store.data.habitLogs),
                            week: Rules.weekCount(habit, on: today, logs: store.data.habitLogs),
                            action: { store.toggleHabit(habit, on: today) }
                        )
                    }
                }
            }
        }
        .sheet(item: $sheet) { route in
            switch route {
            case .event(let event):
                EventEditorView(event: event, date: today)
            case .diary(let diary):
                DiaryEditorView(diary: diary, date: today)
            case .habit(let habit):
                HabitEditorView(habit: habit)
            }
        }
    }
}

private struct FocusSummaryCard: View {
    let timer: ActiveTimer?
    let elapsedMillis: Int64
    let todaySeconds: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: "hourglass")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(Theme.sageDark)
                    .frame(width: 48, height: 48)
                    .background(Theme.sageSoft.opacity(0.8), in: Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(timer == nil ? "给自己一段专注时间" : "正在进行 · \(timer?.mode ?? "专注")")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(timer.map { formatted(Rules.remaining($0, elapsed: elapsedMillis)) }
                        ?? "今天已专注 \(todaySeconds / 60) 分钟")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondary)
                }

                Spacer()

                Image(systemName: "play.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Theme.sage, in: Circle())
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private func formatted(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct HabitTodayRow: View {
    let habit: Habit
    let done: Bool
    let week: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24))
                    .foregroundStyle(done ? Theme.sage : Theme.secondary.opacity(0.5))

                VStack(alignment: .leading, spacing: 3) {
                    Text(habit.title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.ink)
                    Text("本周 \(week) 天 · \(frequencyLabel)")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary)
                }

                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.line.opacity(0.7), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("habit.today.\(habit.id)")
    }

    private var frequencyLabel: String {
        switch habit.frequency {
        case .daily: return "每天"
        case .weekdays: return "按星期"
        case .weekly: return "每周 \(habit.weeklyTarget) 天"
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
