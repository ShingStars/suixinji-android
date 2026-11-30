import Foundation

enum HTMLCourseImportError: LocalizedError, Equatable {
    case noTable
    case noCourses
    case missingHeader
    case invalidRow(Int, String)

    var errorDescription: String? {
        switch self {
        case .noTable:
            return "HTML 中没有找到表格。"
        case .noCourses:
            return "HTML 表格中没有找到课程。"
        case .missingHeader:
            return "HTML 表格需要“课程”“星期”“开始节/结束节”表头。"
        case .invalidRow(let row, let reason):
            return "第 \(row) 行：\(reason)"
        }
    }
}

/// Imports simple timetable tables from saved HTML pages.
/// It intentionally supports only header-based tables (and seven-column headerless
/// tables); school-specific nested layouts remain out of scope.
enum HTMLCourseImport {
    private static let titleAliases = ["课程", "课程名称", "名称", "name", "title"]
    private static let teacherAliases = ["教师", "老师", "teacher"]
    private static let roomAliases = ["教室", "地点", "room"]
    private static let weekdayAliases = ["星期", "星期几", "weekday", "day"]
    private static let fromAliases = ["开始节", "起始节", "start", "fromslot"]
    private static let toAliases = ["结束节", "end", "toslot"]
    private static let weeksAliases = ["周次", "weeks", "week"]

    static func parse(_ html: String) throws -> [CourseCSVRow] {
        let withoutScripts = html
            .replacingOccurrences(of: "(?is)<script\\b.*?</script>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "(?is)<style\\b.*?</style>", with: " ", options: .regularExpression)

        let tables = captures("(?is)<table\\b[^>]*>(.*?)</table>", in: withoutScripts)
        guard !tables.isEmpty else { throw HTMLCourseImportError.noTable }

        var lastError: Error?
        for table in tables {
            do {
                let rows = try parseTable(table)
                if !rows.isEmpty {
                    return rows
                }
            } catch {
                lastError = error
            }
        }
        throw lastError ?? HTMLCourseImportError.noCourses
    }

    private static func parseTable(_ table: String) throws -> [CourseCSVRow] {
        let rowBodies = captures("(?is)<tr\\b[^>]*>(.*?)</tr>", in: table)
        guard !rowBodies.isEmpty else { return [] }

        let cells = rowBodies.map { row in
            captures("(?is)<t[hd]\\b[^>]*>(.*?)</t[hd]>", in: row).map(text)
        }

        guard let headerIndex = cells.firstIndex(where: isHeaderRow) else {
            return try parseHeaderless(cells)
        }

        let header = cells[headerIndex]
        var indexes: [String: Int] = [:]
        for (index, name) in header.enumerated() where !name.isEmpty {
            let key = normalize(name)
            if indexes[key] == nil {
                indexes[key] = index
            }
        }

        guard column(indexes, titleAliases) != nil,
              column(indexes, weekdayAliases) != nil else {
            throw HTMLCourseImportError.missingHeader
        }

        var result: [CourseCSVRow] = []
        for index in cells.index(after: headerIndex)..<cells.endIndex {
            let row = cells[index]
            guard !row.allSatisfy({ $0.isEmpty }) else { continue }
            if let parsed = try parseRow(
                row,
                indexes: indexes,
                number: result.count + 1
            ) {
                result.append(parsed)
            }
        }
        return result
    }

    private static func parseHeaderless(_ rows: [[String]]) throws -> [CourseCSVRow] {
        guard rows.contains(where: { $0.count >= 7 }) else { return [] }

        var indexes: [String: Int] = [:]
        for alias in titleAliases { indexes[alias] = 0 }
        for alias in teacherAliases { indexes[alias] = 1 }
        for alias in roomAliases { indexes[alias] = 2 }
        for alias in weekdayAliases { indexes[alias] = 3 }
        for alias in fromAliases { indexes[alias] = 4 }
        for alias in toAliases { indexes[alias] = 5 }
        for alias in weeksAliases { indexes[alias] = 6 }

        var result: [CourseCSVRow] = []
        for row in rows {
            guard !row.allSatisfy({ $0.isEmpty }) else { continue }
            if let parsed = try parseRow(
                row,
                indexes: indexes,
                number: result.count + 1
            ) {
                result.append(parsed)
            }
        }
        return result
    }

    private static func parseRow(
        _ row: [String],
        indexes: [String: Int],
        number: Int
    ) throws -> CourseCSVRow? {
        guard let title = value(row, indexes, titleAliases)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
            !title.isEmpty else {
            return nil
        }

        let weekdayText = value(row, indexes, weekdayAliases) ?? "1"
        guard let weekday = CourseCSV.weekday(weekdayText) else {
            throw HTMLCourseImportError.invalidRow(number, "无法识别星期「\(weekdayText)」")
        }

        let fromText = value(row, indexes, fromAliases) ?? "1"
        let toText = value(row, indexes, toAliases) ?? fromText
        guard let fromSlot = Int(fromText.trimmingCharacters(in: .whitespaces)),
              let toSlot = Int(toText.trimmingCharacters(in: .whitespaces)),
              fromSlot >= 1, toSlot >= fromSlot, toSlot <= 20 else {
            throw HTMLCourseImportError.invalidRow(number, "节次需要是 1–20，且结束节不早于开始节")
        }

        return CourseCSVRow(
            title: title,
            teacher: value(row, indexes, teacherAliases)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            room: value(row, indexes, roomAliases)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            weekday: weekday,
            fromSlot: fromSlot,
            toSlot: toSlot,
            weeks: CourseCSV.parseWeeks(value(row, indexes, weeksAliases) ?? "")
        )
    }

    private static func isHeaderRow(_ row: [String]) -> Bool {
        row.contains { cell in
            let name = normalize(cell)
            return titleAliases.contains(name) || weekdayAliases.contains(name)
        }
    }

    private static func text(_ cell: String) -> String {
        var result = cell
            .replacingOccurrences(of: "(?i)<br\\s*/?>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
        result = decodeEntities(result)
        result = result.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func decodeEntities(_ text: String) -> String {
        var result = text
        let named = [
            "&nbsp;": " ",
            "&lt;": "<",
            "&gt;": ">",
            "&quot;": "\"",
            "&#39;": "'",
            "&apos;": "'",
            "&amp;": "&"
        ]
        for (entity, value) in named {
            result = result.replacingOccurrences(of: entity, with: value)
        }
        return result
    }

    private static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{3000}", with: "")
            .lowercased()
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
        _ row: [String],
        _ indexes: [String: Int],
        _ aliases: [String]
    ) -> String? {
        guard let index = column(indexes, aliases), index < row.count else { return nil }
        return row[index]
    }

    private static func captures(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let source = text as NSString
        let range = NSRange(location: 0, length: source.length)
        return regex.matches(in: text, range: range).compactMap { match in
            guard match.numberOfRanges > 1 else { return nil }
            return source.substring(with: match.range(at: 1))
        }
    }
}
