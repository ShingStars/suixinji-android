import XCTest
@testable import SuixinjiCore

final class RulesTests: XCTestCase {
    private func day(_ value: String) -> Day {
        guard let day = Day(iso: value) else {
            fatalError("Invalid test day: \(value)")
        }
        return day
    }

    private func json<T: Encodable>(_ value: T) -> String {
        let data = try! JSONEncoder().encode(value)
        return String(data: data, encoding: .utf8)!
    }

    func testMonthlyMissingDayIsSkippedAndLeapDayWorks() {
        let january = Event(date: "2024-01-31", repeatRule: .monthly)
        XCTAssertFalse(Rules.eventOccurs(january, on: day("2024-02-29")))
        XCTAssertTrue(Rules.eventOccurs(january, on: day("2024-03-31")))

        let leap = Event(date: "2024-02-29", repeatRule: .monthly)
        XCTAssertTrue(Rules.eventOccurs(leap, on: day("2024-03-29")))
    }

    func testWeekdayAndEndDateAreRespected() {
        let event = Event(
            date: "2026-10-19",
            repeatRule: .weekdays,
            weekdays: [1, 3],
            repeatUntil: "2026-10-26"
        )
        XCTAssertFalse(Rules.eventOccurs(event, on: day("2026-10-18")))
        XCTAssertTrue(Rules.eventOccurs(event, on: day("2026-10-21")))
        XCTAssertFalse(Rules.eventOccurs(event, on: day("2026-10-28")))
    }

    func testMovedOccurrenceDoesNotHideNormalOccurrenceOnTargetDay() {
        let event = Event(title: "每天读书", date: "2026-10-19", repeatRule: .daily)
        let movedID = "event:\(event.id):2026-10-19"
        let replacement = Event(title: "补上的读书", date: "2026-10-20")
        let moved = Occurrence(
            id: movedID,
            ownerId: event.id,
            date: "2026-10-19",
            replacement: json(replacement),
            movedDate: "2026-10-20"
        )
        var data = AppData()
        data.events = [event]
        data.occurrences = [moved]

        XCTAssertEqual(Rules.agenda(data, on: day("2026-10-19")).count, 0)
        XCTAssertEqual(Rules.agenda(data, on: day("2026-10-20")).count, 2)
    }

    func testCompletedHistorySurvivesSeriesEdits() {
        let old = Event(title: "旧安排", date: "2026-10-19", repeatRule: .weekly)
        let exception = Occurrence(
            id: "event:\(old.id):2026-10-19",
            ownerId: old.id,
            date: "2026-10-19",
            completed: true,
            snapshot: json(old)
        )
        let current = Event(
            id: old.id,
            title: "新安排",
            date: "2026-10-20",
            repeatRule: .weekly
        )
        var data = AppData()
        data.events = [current]
        data.occurrences = [exception]

        let items = Rules.agenda(data, on: day("2026-10-19"))
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.title, "旧安排")
        XCTAssertEqual(items.first?.complete, true)
    }

    func testTeachingWeekUsesMondayAndExplicitWeeks() {
        let term = Term(startDate: "2026-09-02", weeks: 20)
        let course = Course(termId: term.id, weekday: 1, weeks: [1, 3])

        XCTAssertEqual(Rules.termWeek(term, on: day("2026-09-06")), 1)
        XCTAssertEqual(Rules.termWeek(term, on: day("2026-09-07")), 2)
        XCTAssertFalse(Rules.courseOccurs(course, term: term, on: day("2026-08-31")))
        XCTAssertFalse(Rules.courseOccurs(course, term: term, on: day("2026-09-07")))
        XCTAssertTrue(Rules.courseOccurs(course, term: term, on: day("2026-09-14")))
    }

    func testWeeklyHabitCountsDistinctCompletedDates() {
        let habit = Habit(
            numeric: true,
            target: 10,
            frequency: .weekly,
            weeklyTarget: 2,
            createdDate: "2026-10-01"
        )
        let logs = [
            HabitLog(habitId: habit.id, date: "2026-10-19", value: 6),
            HabitLog(habitId: habit.id, date: "2026-10-19", value: 5),
            HabitLog(habitId: habit.id, date: "2026-10-20", value: 9)
        ]
        XCTAssertEqual(Rules.weekCount(habit, on: day("2026-10-20"), logs: logs), 1)
        XCTAssertFalse(Rules.periodDone(habit, on: day("2026-10-20"), logs: logs))
    }

    func testRestDayDoesNotSkipAMissedScheduledDay() {
        let habit = Habit(
            frequency: .weekdays,
            weekdays: [1, 3, 5],
            createdDate: "2026-10-12"
        )
        let logs = [
            HabitLog(habitId: habit.id, date: "2026-10-14"),
            HabitLog(habitId: habit.id, date: "2026-10-12")
        ]
        XCTAssertEqual(Rules.streak(habit, logs: logs, now: day("2026-10-18")), 0)
    }

    func testBackfillRestoresAStreak() {
        let habit = Habit(createdDate: "2026-10-17")
        let logs = [
            HabitLog(habitId: habit.id, date: "2026-10-17"),
            HabitLog(habitId: habit.id, date: "2026-10-19")
        ]
        XCTAssertEqual(Rules.streak(habit, logs: logs, now: day("2026-10-19")), 1)

        let filled = logs + [
            HabitLog(habitId: habit.id, date: "2026-10-18", backfill: true)
        ]
        XCTAssertEqual(Rules.streak(habit, logs: filled, now: day("2026-10-19")), 3)
    }

    func testCountdownUsesElapsedTimeAndPauseFreezesIt() {
        let timer = ActiveTimer(
            duration: 1500,
            remaining: 100,
            running: true,
            baseElapsed: 10_000
        )
        XCTAssertEqual(Rules.remaining(timer, elapsed: 40_000), 70)
        XCTAssertEqual(Rules.remaining(timer, elapsed: 200_000), 0)

        var paused = timer
        paused.running = false
        XCTAssertEqual(Rules.remaining(paused, elapsed: 40_000), 100)
    }

    func testEventKeepsAndroidRepeatKey() throws {
        let event = Event(title: "每周例会", repeatRule: .weekly)
        let data = try JSONEncoder().encode(event)
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )
        XCTAssertEqual(object["repeat"] as? String, "WEEKLY")

        let decoded = try JSONDecoder().decode(Event.self, from: data)
        XCTAssertEqual(decoded.repeatRule, .weekly)
        XCTAssertEqual(decoded.title, "每周例会")
    }
}
