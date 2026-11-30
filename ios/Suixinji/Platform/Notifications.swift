import Foundation
import UserNotifications
import SuixinjiCore

enum NotificationScheduler {
    static let center = UNUserNotificationCenter.current()

    static func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// 重新排程未来 60 天内的提醒。iOS 最多保留 64 条待发通知，
    /// 因此按触发时间排序后只保留前 60 条。
    static func reschedule(_ data: AppData) {
        center.removeAllPendingNotificationRequests()

        let locked = UserDefaults.standard.bool(forKey: "ios.appLock")
        var candidates: [(date: Date, item: AgendaItem)] = []
        var habitCandidates: [(date: Date, habit: Habit, day: Day)] = []
        let today = Day.today()

        for offset in 0..<60 {
            let day = today.adding(days: offset)
            for item in Rules.agenda(data, on: day) {
                guard !item.complete,
                      item.reminder >= 0,
                      item.event?.allDay != true,
                      let start = item.start,
                      isClock(start) else { continue }

                let base = DateBridge.date(day, time: start)
                let fireDate = base.addingTimeInterval(-Double(item.reminder) * 60)
                guard fireDate > Date() else { continue }
                candidates.append((fireDate, item))
            }
        }

        if data.settings.habitNotifications {
            for offset in 0..<8 {
                let day = today.adding(days: offset)
                for habit in data.habits
                    where Rules.habitDue(habit, on: day)
                    && !Rules.done(habit, on: day, logs: data.habitLogs) {
                    guard let time = habit.reminderTime, isClock(time) else { continue }
                    let fireDate = DateBridge.date(day, time: time)
                    guard fireDate > Date() else { continue }
                    habitCandidates.append((fireDate, habit, day))
                }
            }
        }

        let calendar = Calendar.current
        let eventLimit = data.settings.habitNotifications ? 56 : 64
        let sortedEvents = candidates
            .sorted(by: { $0.date < $1.date })
            .prefix(eventLimit)
        let sortedHabits = habitCandidates
            .sorted(by: { $0.date < $1.date })
            .prefix(max(0, 64 - sortedEvents.count))

        for (index, candidate) in sortedEvents.enumerated() {
            let item = candidate.item
            let content = UNMutableNotificationContent()
            content.title = "随心记 · \(item.kind == "course" ? "课程" : "日程")"
            if locked {
                content.body = "你有一条新的提醒"
            } else {
                let timeText = item.start.map { "\($0) " } ?? ""
                content.body = "\(timeText)\(item.title)"
            }
            content.sound = .default
            content.userInfo = ["ownerId": item.ownerId, "date": item.date]

            add(
                content: content,
                fireDate: candidate.date,
                identifier: "suixinji.event.\(index).\(item.ownerId)",
                calendar: calendar
            )
        }

        for (index, candidate) in sortedHabits.enumerated() {
            let habit = candidate.habit
            let content = UNMutableNotificationContent()
            content.title = "随心记 · 习惯"
            if locked {
                content.body = "你有一条新的提醒"
            } else {
                let time = habit.reminderTime.map { "\($0) " } ?? ""
                content.body = "\(time)该打卡了：\(habit.title)"
            }
            content.sound = .default
            content.userInfo = ["habitId": habit.id, "date": candidate.day.iso]

            add(
                content: content,
                fireDate: candidate.date,
                identifier: "suixinji.habit.\(index).\(habit.id)",
                calendar: calendar
            )
        }
    }

    private static func add(
        content: UNMutableNotificationContent,
        fireDate: Date,
        identifier: String,
        calendar: Calendar
    ) {
        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: components,
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: identifier,
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    private static func isClock(_ value: String) -> Bool {
        let parts = value.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else { return false }
        return (0...23).contains(hour) && (0...59).contains(minute)
    }
}
