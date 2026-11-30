import XCTest
@testable import Suixinji

final class HTMLCourseImportTests: XCTestCase {
    func testParsesHeaderTableAndEntities() throws {
        let html = """
        <html><body>
        <table>
        <tr><th>课程名称</th><th>教师</th><th>教室</th><th>星期</th><th>开始节</th><th>结束节</th><th>周次</th></tr>
        <tr><td>高等数学&nbsp;</td><td>张老师</td><td>A101</td><td>周一</td><td>1</td><td>2</td><td>1-4周</td></tr>
        <tr><td>大学英语</td><td>李老师</td><td>B202</td><td>星期三</td><td>5</td><td>6</td><td>2,4</td></tr>
        </table>
        </body></html>
        """
        let rows = try HTMLCourseImport.parse(html)
        XCTAssertEqual(rows.count, 2)
        XCTAssertEqual(rows[0].title, "高等数学")
        XCTAssertEqual(rows[0].room, "A101")
        XCTAssertEqual(rows[0].weekday, 1)
        XCTAssertEqual(rows[0].fromSlot, 1)
        XCTAssertEqual(rows[0].toSlot, 2)
        XCTAssertEqual(rows[0].weeks, [1, 2, 3, 4])
        XCTAssertEqual(rows[1].weekday, 3)
        XCTAssertEqual(rows[1].weeks, [2, 4])
    }

    func testParsesHeaderlessTable() throws {
        let html = """
        <table>
        <tr><td>线性代数</td><td>王老师</td><td>C303</td><td>星期二</td><td>3</td><td>4</td><td>1-16单</td></tr>
        </table>
        """
        let rows = try HTMLCourseImport.parse(html)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows[0].weekday, 2)
        XCTAssertEqual(rows[0].fromSlot, 3)
        XCTAssertEqual(rows[0].toSlot, 4)
        XCTAssertEqual(rows[0].weeks, Array(stride(from: 1, through: 15, by: 2)))
    }

    func testRejectsTableWithoutWeekdayHeader() {
        let html = "<table><tr><th>课程</th><th>教师</th></tr><tr><td>数学</td><td>张老师</td></tr></table>"
        XCTAssertThrowsError(try HTMLCourseImport.parse(html)) { error in
            XCTAssertEqual(error as? HTMLCourseImportError, .missingHeader)
        }
    }

    func testRejectsPageWithoutTable() {
        let html = "<html><body><p>没有课表</p></body></html>"
        XCTAssertThrowsError(try HTMLCourseImport.parse(html)) { error in
            XCTAssertEqual(error as? HTMLCourseImportError, .noTable)
        }
    }

    func testRejectsInvalidSlot() {
        let html = """
        <table>
        <tr><th>课程</th><th>星期</th><th>开始节</th><th>结束节</th></tr>
        <tr><td>坏数据</td><td>周一</td><td>21</td><td>22</td></tr>
        </table>
        """
        XCTAssertThrowsError(try HTMLCourseImport.parse(html))
    }
}
