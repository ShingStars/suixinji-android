import XCTest

final class AContentFlowUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCreateEventDiaryHabitAndCourse() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest-reset"]
        app.launch()

        XCTAssertTrue(app.staticTexts["screen.today.title"].waitForExistence(timeout: 10))

        // 日程
        app.buttons["today.action.event"].tap()
        let eventTitle = app.textFields["event.title"]
        XCTAssertTrue(eventTitle.waitForExistence(timeout: 5))
        eventTitle.tap()
        eventTitle.typeText("UI Event")
        app.buttons["event.save"].tap()
        XCTAssertTrue(app.staticTexts["UI Event"].waitForExistence(timeout: 8))

        // 日记
        app.buttons["today.action.diary"].tap()
        let diaryTitle = app.textFields["diary.title"]
        XCTAssertTrue(diaryTitle.waitForExistence(timeout: 5))
        diaryTitle.tap()
        diaryTitle.typeText("UI Diary")
        app.buttons["diary.save"].tap()
        app.buttons["tab.records"].tap()
        XCTAssertTrue(app.staticTexts["UI Diary"].waitForExistence(timeout: 8))

        // 习惯
        app.buttons["tab.today"].tap()
        app.buttons["today.action.habit"].tap()
        let habitTitle = app.textFields["habit.title"]
        XCTAssertTrue(habitTitle.waitForExistence(timeout: 5))
        habitTitle.tap()
        habitTitle.typeText("UI Habit")
        app.buttons["habit.save"].tap()
        XCTAssertTrue(app.staticTexts["UI Habit"].waitForExistence(timeout: 8))

        // 课程表：学期 → 课程
        app.buttons["tab.calendar"].tap()
        app.buttons["calendar.timetable"].tap()
        XCTAssertTrue(app.buttons["term.new"].waitForExistence(timeout: 8))
        app.buttons["term.new"].tap()
        XCTAssertTrue(app.buttons["term.save"].waitForExistence(timeout: 5))
        app.buttons["term.save"].tap()
        XCTAssertTrue(app.buttons["timetable.addCourse"].waitForExistence(timeout: 8))
        app.buttons["timetable.addCourse"].tap()

        let courseTitle = app.textFields["course.title"]
        XCTAssertTrue(courseTitle.waitForExistence(timeout: 5))
        courseTitle.tap()
        courseTitle.typeText("UI Course")
        let room = app.textFields["course.room"]
        if room.exists {
            room.tap()
            room.typeText("A101")
        }
        app.buttons["course.save"].tap()
        XCTAssertTrue(app.staticTexts["UI Course"].waitForExistence(timeout: 8))

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "content-flow"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
