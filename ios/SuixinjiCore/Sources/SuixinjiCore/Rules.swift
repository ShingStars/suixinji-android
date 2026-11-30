import Foundation

public enum Rules {
    public static func eventOccurs(_ event: Event, on date: Day) -> Bool {
        guard let base = Day(iso: event.date) else { return false }
        if date < base { return false }
        if let value = event.repeatUntil, !value.isEmpty, let limit = Day(iso: value), date > limit {
            return false
        }

        switch event.repeatRule {
        case .never:
            return date == base
        case .daily:
            return true
        case .weekly:
            return date.weekday == base.weekday
        case .monthly:
            return date.day == base.day
        case .weekdays:
            return event.weekdays.contains(date.weekday)
        }
    }

    public static func termWeek(_ term: Term, on date: Day) -> Int {
        guard let start = Day(iso: term.startDate) else { return 0 }
        return start.startOfWeek().days(until: date) / 7 + 1
    }

    public static func courseOccurs(_ course: Course, term: Term, on date: Day) -> Bool {
        guard let start = Day(iso: term.startDate) else { return false }
        if date < start { return false }
        let week = termWeek(term, on: date)
        return (1...term.weeks).contains(week)
            && course.weeks.contains(week)
            && date.weekday == course.weekday
    }

    public static func agenda(_ data: AppData, on date: Day) -> [AgendaItem] {
        let ds = date.iso
        var overrides: [String: Occurrence] = [:]
        for occurrence in data.occurrences {
            overrides[occurrence.id] = occurrence
        }

        var result: [AgendaItem] = []

        for base in data.events {
            let regularID = "event:\(base.id):\(ds)"
            var candidates: [(String, Occurrence?)] = [(regularID, overrides[regularID])]
            for occurrence in data.occurrences
                where occurrence.ownerId == base.id
                    && occurrence.movedDate == ds
                    && occurrence.date != ds {
                candidates.append((occurrence.id, occurrence))
            }

            for (id, override) in candidates {
                if override?.cancelled == true { continue }
                if let moved = override?.movedDate, moved != ds { continue }
                let isRegular = eventOccurs(base, on: date)
                if !isRegular && override?.replacement == nil && override?.snapshot == nil { continue }

                let payload = (override?.completed == true) ? override?.snapshot : override?.replacement
                let event = decode(Event.self, payload) ?? base
                result.append(
                    AgendaItem(
                        id: id,
                        ownerId: base.id,
                        date: ds,
                        title: event.title,
                        subtitle: event.category,
                        start: event.allDay ? nil : event.start,
                        end: event.allDay ? nil : event.end,
                        color: event.color,
                        kind: "event",
                        complete: override?.completed == true,
                        reminder: event.reminder,
                        event: event
                    )
                )
            }
        }

        for base in data.courses {
            guard let term = data.terms.first(where: { $0.id == base.termId }) else { continue }
            let regularID = "course:\(base.id):\(ds)"
            var candidates: [(String, Occurrence?)] = [(regularID, overrides[regularID])]
            for occurrence in data.occurrences
                where occurrence.ownerId == base.id
                    && occurrence.movedDate == ds
                    && occurrence.date != ds {
                candidates.append((occurrence.id, occurrence))
            }

            for (id, override) in candidates {
                if let moved = override?.movedDate, moved != ds { continue }
                if override?.cancelled == true { continue }
                if !courseOccurs(base, term: term, on: date) && override?.replacement == nil { continue }

                let course = decode(Course.self, override?.replacement) ?? base
                guard course.fromSlot >= 1,
                      course.toSlot >= 1,
                      term.slots.indices.contains(course.fromSlot - 1),
                      term.slots.indices.contains(course.toSlot - 1) else {
                    continue
                }
                let start = term.slots[course.fromSlot - 1].start
                let end = term.slots[course.toSlot - 1].end
                let subtitle = [course.room, course.teacher]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · ")
                result.append(
                    AgendaItem(
                        id: id,
                        ownerId: base.id,
                        date: ds,
                        title: course.title,
                        subtitle: subtitle,
                        start: start,
                        end: end,
                        color: course.color,
                        kind: "course",
                        reminder: course.reminder,
                        course: course
                    )
                )
            }
        }

        return result.sorted {
            let lhs = $0.start ?? "00:00"
            let rhs = $1.start ?? "00:00"
            if lhs != rhs { return lhs < rhs }
            return $0.title < $1.title
        }
    }

    public static func habitDue(_ habit: Habit, on date: Day) -> Bool {
        guard let created = Day(iso: habit.createdDate), date >= created else { return false }
        switch habit.frequency {
        case .weekdays:
            return habit.weekdays.contains(date.weekday)
        case .daily, .weekly:
            return true
        }
    }

    public static func value(_ habit: Habit, on date: Day, logs: [HabitLog]) -> Double {
        let ds = date.iso
        return logs
            .filter { $0.habitId == habit.id && $0.date == ds }
            .reduce(0) { $0 + $1.value }
    }

    public static func done(_ habit: Habit, on date: Day, logs: [HabitLog]) -> Bool {
        value(habit, on: date, logs: logs) + 0.000001 >= (habit.numeric ? habit.target : 1.0)
    }

    public static func monday(of date: Day) -> Day {
        date.startOfWeek()
    }

    public static func weekCount(_ habit: Habit, on date: Day, logs: [HabitLog]) -> Int {
        let monday = monday(of: date)
        return (0...6).reduce(into: 0) { count, offset in
            if done(habit, on: monday.adding(days: offset), logs: logs) {
                count += 1
            }
        }
    }

    public static func periodDone(_ habit: Habit, on date: Day, logs: [HabitLog]) -> Bool {
        if habit.frequency == .weekly {
            return weekCount(habit, on: date, logs: logs) >= habit.weeklyTarget
        }
        return done(habit, on: date, logs: logs)
    }

    public static func streak(_ habit: Habit, logs: [HabitLog], now: Day = .today()) -> Int {
        guard let created = Day(iso: habit.createdDate) else { return 0 }
        var cursor = habit.frequency == .weekly ? monday(of: now) : now
        let limit = habit.frequency == .weekly ? monday(of: created) : created
        var count = 0
        var first = true

        while cursor >= limit {
            if habit.frequency == .weekly {
                if weekCount(habit, on: cursor, logs: logs) >= habit.weeklyTarget {
                    count += 1
                } else if !first {
                    break
                }
                cursor = cursor.adding(days: -7)
            } else {
                if habitDue(habit, on: cursor) {
                    if done(habit, on: cursor, logs: logs) {
                        count += 1
                    } else if cursor != now {
                        break
                    }
                    first = false
                }
                cursor = cursor.adding(days: -1)
                continue
            }
            first = false
        }
        return count
    }

    public static func conflicts(
        _ items: [AgendaItem],
        start: String,
        end: String,
        excluding ownerId: String
    ) -> Bool {
        guard let startMinutes = Clock.minutes(start),
              let endMinutes = Clock.minutes(end) else {
            return false
        }
        return items.contains { item in
            guard item.ownerId != ownerId,
                  let itemStart = item.start.flatMap({ Clock.minutes($0) }),
                  let itemEnd = item.end.flatMap({ Clock.minutes($0) }) else {
                return false
            }
            return itemStart < endMinutes && startMinutes < itemEnd
        }
    }

    public static func remaining(_ timer: ActiveTimer, elapsed: Int64) -> Int {
        guard timer.running else { return timer.remaining }
        let consumed = max(0, elapsed - timer.baseElapsed) / 1000
        return max(0, timer.remaining - Int(consumed))
    }

    private static func decode<T: Decodable>(_ type: T.Type, _ json: String?) -> T? {
        guard let json, let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
