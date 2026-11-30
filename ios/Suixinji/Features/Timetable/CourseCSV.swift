import Foundation

struct CourseCSVRow {
    var title: String
    var teacher: String
    var room: String
    var weekday: Int
    var fromSlot: Int
    var toSlot: Int
    var weeks: [Int]
}

enum CourseCSVError: LocalizedError {
    case empty
    case invalidLine(Int, String)
    case missingTitle

    var errorDescription: String? {
        switch self {
        case .empty:
            return "CSV 文件是空的。"
        case .invalidLine(let line, let reason):
            return "第 \(line) 行：\(reason)"
        case .missingTitle:
            return "至少需要一列课程名称。"
        }
    }
}

enum CourseCSV {
    private static let titleAliases = ["课程", "课程名称", "名称", "name", "title"]
    private static let teacherAliases = ["教师", "老师", "teacher"]
    private static let roomAliases = ["教室", "地点", "room"]
    private static let weekdayAliases = ["星期", "星期几", "weekday", "day"]
    private static let fromAliases = ["开始节", "起始节", "start", "fromslot"]
    private static let toAliases = ["结束节", "end", "toslot"]
    private static let weeksAliases = ["周次", "weeks", "week"]

    static func parse(_ text: String) throws -> [CourseCSVRow] {
        var content = text
        if content.hasPrefix("\u{FEFF}") {
            content.removeFirst()
        }
        let records = parseRecords(content)
            .filter { !$0.allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty } }
        guard !records.isEmpty else { throw CourseCSVError.empty }

        let normalizedHeader = records[0].map { normalize($0) }
        let hasHeader = normalizedHeader.contains { header in
            titleAliases.contains(header) || weekdayAliases.contains(header)
        }

        let indexes: [String: Int]
        let startIndex: Int
        if hasHeader {
            var map: [String: Int] = [:]
            for (index, name) in normalizedHeader.enumerated() where map[name] == nil {
                map[name] = index
            }
            indexes = map
            startIndex = 1
        } else {
            var map: [String: Int] = [:]
            for alias in titleAliases { map[alias] = 0 }
            for alias in teacherAliases { map[alias] = 1 }
            for alias in roomAliases { map[alias] = 2 }
            for alias in weekdayAliases { map[alias] = 3 }
            for alias in fromAliases { map[alias] = 4 }
            for alias in toAliases { map[alias] = 5 }
            for alias in weeksAliases { map[alias] = 6 }
            indexes = map
            startIndex = 0
        }

        guard column(indexes, titleAliases) != nil || !hasHeader else {
            throw CourseCSVError.missingTitle
        }

        var rows: [CourseCSVRow] = []
        for (offset, record) in records.enumerated() where offset >= startIndex {
            let line = offset + 1
            guard let title = value(record, indexes, titleAliases)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                !title.isEmpty else {
                continue
            }

            let weekdayText = value(record, indexes, weekdayAliases) ?? "1"
            guard let weekday = weekday(weekdayText) else {
                throw CourseCSVError.invalidLine(line, "无法识别星期「\(weekdayText)」")
            }

            let fromText = value(record, indexes, fromAliases) ?? "1"
            let toText = value(record, indexes, toAliases) ?? fromText
            guard let fromSlot = Int(fromText.trimmingCharacters(in: .whitespaces)),
                  let toSlot = Int(toText.trimmingCharacters(in: .whitespaces)),
                  fromSlot >= 1, toSlot >= fromSlot, toSlot <= 20 else {
                throw CourseCSVError.invalidLine(line, "节次需要是 1–20，且结束节不早于开始节")
            }

            let weeksText = value(record, indexes, weeksAliases) ?? ""
            rows.append(
                CourseCSVRow(
                    title: title,
                    teacher: value(record, indexes, teacherAliases)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                    room: value(record, indexes, roomAliases)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                    weekday: weekday,
                    fromSlot: fromSlot,
                    toSlot: toSlot,
                    weeks: parseWeeks(weeksText)
                )
            )
        }

        guard !rows.isEmpty else { throw CourseCSVError.empty }
        return rows
    }

    private static func parseRecords(_ text: String) -> [[String]] {
        let characters = Array(text)
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var index = 0

        while index < characters.count {
            let character = characters[index]
            if inQuotes {
                if character == "\"" {
                    if index + 1 < characters.count, characters[index + 1] == "\"" {
                        field.append("\"")
                        index += 2
                    } else {
                        inQuotes = false
                        index += 1
                    }
                } else {
                    field.append(character)
                    index += 1
                }
            } else {
                switch character {
                case "\"":
                    inQuotes = true
                    index += 1
                case ",":
                    row.append(field)
                    field = ""
                    index += 1
                case "\n":
                    row.append(field)
                    rows.append(row)
                    row = []
                    field = ""
                    index += 1
                case "\r":
                    index += 1
                default:
                    field.append(character)
                    index += 1
                }
            }
        }

        if !field.isEmpty || !row.isEmpty {
            row.append(field)
            rows.append(row)
        }
        return rows
    }

    private static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
    }

    private static func column(_ indexes: [String: Int], _ aliases: [String]) -> Int? {
        for alias in aliases {
            if let index = indexes[alias] {
                return index
            }
        }
        return nil
    }

    private static func value(
        _ record: [String],
        _ indexes: [String: Int],
        _ aliases: [String]
    ) -> String? {
        guard let index = column(indexes, aliases), index < record.count else { return nil }
        return record[index]
    }

    private static func weekday(_ value: String) -> Int? {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if let number = Int(clean), (1...7).contains(number) {
            return number
        }
        let map: [String: Int] = [
            "周一": 1, "星期一": 1, "一": 1,
            "周二": 2, "星期二": 2, "二": 2,
            "周三": 3, "星期三": 3, "三": 3,
            "周四": 4, "星期四": 4, "四": 4,
            "周五": 5, "星期五": 5, "五": 5,
            "周六": 6, "星期六": 6, "六": 6,
            "周日": 7, "星期日": 7, "周天": 7, "星期天": 7, "日": 7, "天": 7
        ]
        return map[clean]
    }

    static func parseWeeks(_ value: String) -> [Int] {
        let clean = value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "周", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard !clean.isEmpty, clean != "全" else { return [] }

        let odd = clean.contains("单")
        let even = clean.contains("双")
        let numbers = clean
            .replacingOccurrences(of: "单", with: "")
            .replacingOccurrences(of: "双", with: "")
        var result = Set<Int>()

        for part in numbers.split(separator: ",") {
            let pieces = part.split(separator: "-")
            if pieces.count == 2,
               let lower = Int(pieces[0]), let upper = Int(pieces[1]) {
                for week in lower...max(lower, upper) {
                    if odd && week % 2 == 0 { continue }
                    if even && week % 2 == 1 { continue }
                    result.insert(week)
                }
            } else if let week = Int(part) {
                if odd && week % 2 == 0 { continue }
                if even && week % 2 == 1 { continue }
                result.insert(week)
            }
        }
        return result.sorted()
    }
}
