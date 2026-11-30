import XCTest
@testable import SuixinjiCore

final class DayTests: XCTestCase {
    func testISOValidation() throws {
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-10-19")).iso, "2026-10-19")
        XCTAssertNil(Day(iso: "2026-2-01"))
        XCTAssertNil(Day(iso: "2026-02-30"))
        XCTAssertNil(Day(iso: "2026-13-01"))
        XCTAssertNil(Day(iso: "not-a-date"))
    }

    func testWeekday() throws {
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-10-19")).weekday, 1)
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-10-25")).weekday, 7)
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2024-02-29")).weekday, 4)
    }

    func testAddingAcrossYear() throws {
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-12-31")).adding(days: 1).iso, "2027-01-01")
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-01-01")).adding(days: -1).iso, "2025-12-31")
    }

    func testStartOfWeek() throws {
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-10-19")).startOfWeek().iso, "2026-10-19")
        XCTAssertEqual(try XCTUnwrap(Day(iso: "2026-10-25")).startOfWeek().iso, "2026-10-19")
    }

    func testMonthGrid() throws {
        let november = try XCTUnwrap(Day(iso: "2026-11-01"))
        let novemberGrid = november.monthGrid()
        XCTAssertEqual(novemberGrid.count, 42)
        XCTAssertNil(novemberGrid[0])
        XCTAssertEqual(novemberGrid[6]?.iso, "2026-11-01")

        let february = try XCTUnwrap(Day(iso: "2026-02-01"))
        let februaryGrid = february.monthGrid()
        XCTAssertEqual(februaryGrid.count, 35)
        XCTAssertEqual(februaryGrid.compactMap { $0 }.count, 28)
    }

    func testCodable() throws {
        let day = try XCTUnwrap(Day(iso: "2026-10-19"))
        let data = try JSONEncoder().encode(day)
        XCTAssertEqual(String(data: data, encoding: .utf8), "\"2026-10-19\"")
        XCTAssertEqual(try JSONDecoder().decode(Day.self, from: data), day)
    }
}
