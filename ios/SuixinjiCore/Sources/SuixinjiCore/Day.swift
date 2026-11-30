import Foundation

/// 与 Android `java.time.LocalDate` 对应的、无时区的公历日期。
public struct Day: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init?(year: Int, month: Int, day: Int) {
        guard (1...9999).contains(year), (1...12).contains(month), (1...31).contains(day) else {
            return nil
        }
        let calendar = Day.utcCalendar
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
            return nil
        }
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard components.year == year, components.month == month, components.day == day else {
            return nil
        }
        self.year = year
        self.month = month
        self.day = day
    }

    public init?(iso: String) {
        let parts = iso.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else {
            return nil
        }
        self.init(year: year, month: month, day: day)
    }

    public static func today(now: Date = Date(), calendar: Calendar = .current) -> Day {
        let components = calendar.dateComponents([.year, .month, .day], from: now)
        guard let year = components.year,
              let month = components.month,
              let day = components.day,
              let value = Day(year: year, month: month, day: day) else {
            preconditionFailure("Calendar returned an invalid date")
        }
        return value
    }

    public var iso: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// 周一 = 1，周日 = 7。
    public var weekday: Int {
        let value = Day.utcCalendar.component(.weekday, from: date)
        return (value + 5) % 7 + 1
    }

    public var monthTitle: String {
        "\(year) 年 \(month) 月"
    }

    public var weekdayName: String {
        let names = ["一", "二", "三", "四", "五", "六", "日"]
        return names[weekday - 1]
    }

    public var isToday: Bool {
        self == Day.today()
    }

    public func adding(days: Int) -> Day {
        let calendar = Day.utcCalendar
        guard let shifted = calendar.date(byAdding: .day, value: days, to: date) else {
            return self
        }
        let components = calendar.dateComponents([.year, .month, .day], from: shifted)
        guard let year = components.year, let month = components.month, let day = components.day,
              let value = Day(year: year, month: month, day: day) else {
            return self
        }
        return value
    }

    public func startOfWeek() -> Day {
        adding(days: -(weekday - 1))
    }

    /// 两个日期相差的天数；`other` 在之后为正。
    public func days(until other: Day) -> Int {
        Day.utcCalendar.dateComponents([.day], from: date, to: other.date).day ?? 0
    }

    public func daysInMonth() -> Int {
        Day.utcCalendar.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    public func firstDayOfMonth() -> Day {
        Day(year: year, month: month, day: 1)!
    }

    /// 周一为每周第一天的月历格子；只保留实际需要的 5 或 6 行。
    public func monthGrid() -> [Day?] {
        let first = firstDayOfMonth()
        let leading = first.weekday - 1
        let totalDays = daysInMonth()
        let weeks = (leading + totalDays + 6) / 7
        return (0..<(weeks * 7)).map { index in
            let dayNumber = index - leading + 1
            guard dayNumber >= 1, dayNumber <= totalDays else { return nil }
            return Day(year: year, month: month, day: dayNumber)
        }
    }

    public var description: String {
        iso
    }

    public static func < (lhs: Day, rhs: Day) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        guard let day = Day(iso: value) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid day: \(value)")
        }
        self = day
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(iso)
    }

    private var date: Date {
        Day.utcCalendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }
}
