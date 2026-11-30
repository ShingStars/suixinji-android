import Foundation

public func newID() -> String {
    UUID().uuidString.lowercased()
}

public func todayISO() -> String {
    Day.today().iso
}

public func nowMillis() -> Int64 {
    Int64((Date().timeIntervalSince1970 * 1000).rounded())
}

public enum Repeat: String, Codable, CaseIterable, Sendable {
    case never = "NONE"
    case daily = "DAILY"
    case weekly = "WEEKLY"
    case monthly = "MONTHLY"
    case weekdays = "WEEKDAYS"
}

public enum HabitFrequency: String, Codable, CaseIterable, Sendable {
    case daily = "DAILY"
    case weekdays = "WEEKDAYS"
    case weekly = "WEEKLY"
}

public struct Event: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var note: String
    public var date: String
    public var start: String
    public var end: String
    public var allDay: Bool
    public var category: String
    public var color: Int
    public var repeatRule: Repeat
    public var weekdays: [Int]
    public var repeatUntil: String?
    public var reminder: Int

    public init(
        id: String = newID(),
        title: String = "",
        note: String = "",
        date: String = todayISO(),
        start: String = "09:00",
        end: String = "10:00",
        allDay: Bool = false,
        category: String = "生活",
        color: Int = 0,
        repeatRule: Repeat = .never,
        weekdays: [Int] = [],
        repeatUntil: String? = nil,
        reminder: Int = 10
    ) {
        self.id = id
        self.title = title
        self.note = note
        self.date = date
        self.start = start
        self.end = end
        self.allDay = allDay
        self.category = category
        self.color = color
        self.repeatRule = repeatRule
        self.weekdays = weekdays
        self.repeatUntil = repeatUntil
        self.reminder = reminder
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, note, date, start, end, allDay, category, color
        case repeatRule = "repeat"
        case weekdays, repeatUntil, reminder
    }
}

public struct Diary: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var date: String
    public var title: String
    public var body: String
    public var mood: String
    public var tags: String
    public var images: [String]
    public var updatedAt: Int64

    public init(
        id: String = newID(),
        date: String = todayISO(),
        title: String = "",
        body: String = "",
        mood: String = "平静",
        tags: String = "",
        images: [String] = [],
        updatedAt: Int64 = nowMillis()
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.body = body
        self.mood = mood
        self.tags = tags
        self.images = images
        self.updatedAt = updatedAt
    }
}

public struct Habit: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var numeric: Bool
    public var target: Double
    public var unit: String
    public var frequency: HabitFrequency
    public var weekdays: [Int]
    public var weeklyTarget: Int
    public var reminderTime: String?
    public var createdDate: String
    public var color: Int

    public init(
        id: String = newID(),
        title: String = "",
        numeric: Bool = false,
        target: Double = 1.0,
        unit: String = "次",
        frequency: HabitFrequency = .daily,
        weekdays: [Int] = [1, 2, 3, 4, 5],
        weeklyTarget: Int = 3,
        reminderTime: String? = nil,
        createdDate: String = todayISO(),
        color: Int = 0
    ) {
        self.id = id
        self.title = title
        self.numeric = numeric
        self.target = target
        self.unit = unit
        self.frequency = frequency
        self.weekdays = weekdays
        self.weeklyTarget = weeklyTarget
        self.reminderTime = reminderTime
        self.createdDate = createdDate
        self.color = color
    }
}

public struct HabitLog: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var habitId: String
    public var date: String
    public var value: Double
    public var backfill: Bool
    public var recordedAt: Int64

    public init(
        id: String = newID(),
        habitId: String,
        date: String = todayISO(),
        value: Double = 1.0,
        backfill: Bool = false,
        recordedAt: Int64 = nowMillis()
    ) {
        self.id = id
        self.habitId = habitId
        self.date = date
        self.value = value
        self.backfill = backfill
        self.recordedAt = recordedAt
    }
}

public struct LessonTime: Codable, Hashable, Sendable {
    public var start: String
    public var end: String

    public init(start: String, end: String) {
        self.start = start
        self.end = end
    }
}

public let defaultLessonTimes: [LessonTime] = [
    LessonTime(start: "08:00", end: "08:45"),
    LessonTime(start: "08:55", end: "09:40"),
    LessonTime(start: "10:00", end: "10:45"),
    LessonTime(start: "10:55", end: "11:40"),
    LessonTime(start: "14:00", end: "14:45"),
    LessonTime(start: "14:55", end: "15:40"),
    LessonTime(start: "16:00", end: "16:45"),
    LessonTime(start: "16:55", end: "17:40")
]

public struct Term: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var startDate: String
    public var weeks: Int
    public var slots: [LessonTime]

    public init(
        id: String = newID(),
        title: String = "新学期",
        startDate: String = todayISO(),
        weeks: Int = 20,
        slots: [LessonTime] = defaultLessonTimes
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.weeks = weeks
        self.slots = slots
    }
}

public struct Course: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var termId: String
    public var title: String
    public var teacher: String
    public var room: String
    public var weekday: Int
    public var fromSlot: Int
    public var toSlot: Int
    public var weeks: [Int]
    public var reminder: Int
    public var color: Int

    public init(
        id: String = newID(),
        termId: String,
        title: String = "",
        teacher: String = "",
        room: String = "",
        weekday: Int = 1,
        fromSlot: Int = 1,
        toSlot: Int = 2,
        weeks: [Int] = Array(1...20),
        reminder: Int = 10,
        color: Int = 1
    ) {
        self.id = id
        self.termId = termId
        self.title = title
        self.teacher = teacher
        self.room = room
        self.weekday = weekday
        self.fromSlot = fromSlot
        self.toSlot = toSlot
        self.weeks = weeks
        self.reminder = reminder
        self.color = color
    }
}

public struct Occurrence: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var ownerId: String
    public var date: String
    public var kind: String
    public var cancelled: Bool
    public var replacement: String?
    public var completed: Bool
    public var snapshot: String?
    public var movedDate: String?

    public init(
        id: String,
        ownerId: String,
        date: String,
        kind: String = "event",
        cancelled: Bool = false,
        replacement: String? = nil,
        completed: Bool = false,
        snapshot: String? = nil,
        movedDate: String? = nil
    ) {
        self.id = id
        self.ownerId = ownerId
        self.date = date
        self.kind = kind
        self.cancelled = cancelled
        self.replacement = replacement
        self.completed = completed
        self.snapshot = snapshot
        self.movedDate = movedDate
    }
}

public struct FocusSession: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var eventId: String?
    public var title: String
    public var date: String
    public var startedAt: Int64
    public var seconds: Int
    public var status: String
    public var mode: String

    public init(
        id: String = newID(),
        eventId: String? = nil,
        title: String = "自由专注",
        date: String = todayISO(),
        startedAt: Int64 = nowMillis(),
        seconds: Int = 0,
        status: String = "完整",
        mode: String = "专注"
    ) {
        self.id = id
        self.eventId = eventId
        self.title = title
        self.date = date
        self.startedAt = startedAt
        self.seconds = seconds
        self.status = status
        self.mode = mode
    }
}

public struct ActiveTimer: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var eventId: String?
    public var title: String
    public var date: String
    public var mode: String
    public var duration: Int
    public var remaining: Int
    public var running: Bool
    public var baseElapsed: Int64
    public var bootCount: Int
    public var startedAt: Int64

    public init(
        id: String = newID(),
        eventId: String? = nil,
        title: String = "自由专注",
        date: String = todayISO(),
        mode: String = "专注",
        duration: Int = 1500,
        remaining: Int = 1500,
        running: Bool = false,
        baseElapsed: Int64 = 0,
        bootCount: Int = 0,
        startedAt: Int64 = nowMillis()
    ) {
        self.id = id
        self.eventId = eventId
        self.title = title
        self.date = date
        self.mode = mode
        self.duration = duration
        self.remaining = remaining
        self.running = running
        self.baseElapsed = baseElapsed
        self.bootCount = bootCount
        self.startedAt = startedAt
    }
}

public struct Settings: Codable, Hashable, Sendable {
    public var theme: String
    public var focusMinutes: Int
    public var shortMinutes: Int
    public var longMinutes: Int
    public var rounds: Int
    public var eventNotifications: Bool
    public var courseNotifications: Bool
    public var habitNotifications: Bool
    public var focusNotifications: Bool
    public var nickname: String
    public var signature: String
    public var avatar: String?
    public var autoCheckUpdates: Bool

    public init(
        theme: String = "system",
        focusMinutes: Int = 25,
        shortMinutes: Int = 5,
        longMinutes: Int = 15,
        rounds: Int = 4,
        eventNotifications: Bool = true,
        courseNotifications: Bool = true,
        habitNotifications: Bool = true,
        focusNotifications: Bool = true,
        nickname: String = "生活的记录者",
        signature: String = "",
        avatar: String? = nil,
        autoCheckUpdates: Bool = true
    ) {
        self.theme = theme
        self.focusMinutes = focusMinutes
        self.shortMinutes = shortMinutes
        self.longMinutes = longMinutes
        self.rounds = rounds
        self.eventNotifications = eventNotifications
        self.courseNotifications = courseNotifications
        self.habitNotifications = habitNotifications
        self.focusNotifications = focusNotifications
        self.nickname = nickname
        self.signature = signature
        self.avatar = avatar
        self.autoCheckUpdates = autoCheckUpdates
    }
}

public struct StoredRow: Codable, Identifiable, Hashable, Sendable {
    public var id: String
    public var kind: String
    public var payload: String
    public var deletedAt: Int64?

    public init(
        id: String,
        kind: String,
        payload: String,
        deletedAt: Int64? = nil
    ) {
        self.id = id
        self.kind = kind
        self.payload = payload
        self.deletedAt = deletedAt
    }
}

public struct Snapshot: Codable, Hashable, Sendable {
    public var formatVersion: Int
    public var createdAt: Int64
    public var rows: [StoredRow]

    public init(
        formatVersion: Int = 1,
        createdAt: Int64 = nowMillis(),
        rows: [StoredRow]
    ) {
        self.formatVersion = formatVersion
        self.createdAt = createdAt
        self.rows = rows
    }
}

public struct AppData: Codable, Sendable {
    public var events: [Event]
    public var diaries: [Diary]
    public var habits: [Habit]
    public var habitLogs: [HabitLog]
    public var terms: [Term]
    public var courses: [Course]
    public var occurrences: [Occurrence]
    public var sessions: [FocusSession]
    public var activeTimer: ActiveTimer?
    public var settings: Settings

    public init(
        events: [Event] = [],
        diaries: [Diary] = [],
        habits: [Habit] = [],
        habitLogs: [HabitLog] = [],
        terms: [Term] = [],
        courses: [Course] = [],
        occurrences: [Occurrence] = [],
        sessions: [FocusSession] = [],
        activeTimer: ActiveTimer? = nil,
        settings: Settings = Settings()
    ) {
        self.events = events
        self.diaries = diaries
        self.habits = habits
        self.habitLogs = habitLogs
        self.terms = terms
        self.courses = courses
        self.occurrences = occurrences
        self.sessions = sessions
        self.activeTimer = activeTimer
        self.settings = settings
    }

    public static let empty = AppData()
}

public struct AgendaItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let ownerId: String
    public let date: String
    public let title: String
    public let subtitle: String
    public let start: String?
    public let end: String?
    public let color: Int
    public let kind: String
    public let complete: Bool
    public let reminder: Int
    public let event: Event?
    public let course: Course?

    public init(
        id: String,
        ownerId: String,
        date: String,
        title: String,
        subtitle: String,
        start: String?,
        end: String?,
        color: Int,
        kind: String,
        complete: Bool = false,
        reminder: Int = -1,
        event: Event? = nil,
        course: Course? = nil
    ) {
        self.id = id
        self.ownerId = ownerId
        self.date = date
        self.title = title
        self.subtitle = subtitle
        self.start = start
        self.end = end
        self.color = color
        self.kind = kind
        self.complete = complete
        self.reminder = reminder
        self.event = event
        self.course = course
    }

    public var timeLabel: String {
        guard let start, let end else { return "全天" }
        return "\(start)–\(end)"
    }
}

public enum Clock {
    public static func minutes(_ value: String) -> Int? {
        let parts = value.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2,
              parts[0].count == 2,
              parts[1].count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute) else {
            return nil
        }
        return hour * 60 + minute
    }

    public static func isValid(_ value: String) -> Bool {
        minutes(value) != nil
    }
}
