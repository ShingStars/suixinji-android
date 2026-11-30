import XCTest
@testable import Suixinji

final class CourseCSVTests: XCTestCase {
    func testParsesHeaderAndQuotedWeeks() throws {
        let csv = """
        课程名称,教师,教室,星期,开始节,结束节,周次
        高等数学,张老师,A101,周一,1,2,"1,3-5"
        大学英语,李老师,B202,3,5,6,2
        """
        let rows = try CourseCSV.parse(csv)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows[0].title, "高等数学")
        XCTAssertEqual(rows[0].teacher, "张老师")
        XCTAssertEqual(rows[0].room, "A101")
        XCTAssertEqual(rows[0].weekday, 1)
        XCTAssertEqual(rows[0].fromSlot, 1)
        XCTAssertEqual(rows[0].toSlot, 2)
        XCTAssertEqual(rows[0].weeks, [1, 3, 4, 5])
        XCTAssertEqual(rows[1].weekday, 3)
        XCTAssertEqual(rows[1].weeks, [2])
    }

    func testParsesWithoutHeader() throws {
        let csv = "线性代数,王老师,C303,星期二,3,4,1-16单\n"
        let rows = try CourseCSV.parse(csv)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].weekday, 2)
        XCTAssertEqual(rows[0].fromSlot, 3)
        XCTAssertEqual(rows[0].toSlot, 4)
        XCTAssertEqual(rows[0].weeks, Array(stride(from: 1, through: 15, by: 2)))
    }

    func testEmptyWeeksMeansAllWeeks() throws {
        let csv = "课程,教师,教室,星期,开始节,结束节\n体育,赵老师,操场,周日,7,8\n"
        let rows = try CourseCSV.parse(csv)
        XCTAssertEqual(rows.first?.weeks, [])
        XCTAssertEqual(rows.first?.weekday, 7)
    }

    func testRejectsInvalidWeekday() {
        let csv = "课程,教师,教室,星期,开始节,结束节,周次\n坏数据,老师,A101,星期八,1,2,1\n"
        XCTAssertThrowsError(try CourseCSV.parse(csv))
    }

    func testRejectsOutOfRangeSlots() {
        let csv = "课程,教师,教室,星期,开始节,结束节,周次\n坏数据,老师,A101,1,21,22,1\n"
        XCTAssertThrowsError(try CourseCSV.parse(csv))
    }
}
