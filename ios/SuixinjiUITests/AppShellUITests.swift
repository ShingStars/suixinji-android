import XCTest

final class AppShellUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAllTabsOpen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest-reset"]
        app.launch()

        let todayTitle = app.staticTexts["screen.today.title"]
        XCTAssertTrue(todayTitle.waitForExistence(timeout: 20))
        XCTAssertEqual(todayTitle.label, "今天，慢慢来")

        let destinations = [
            ("calendar", "日历"),
            ("records", "记录"),
            ("focus", "专注"),
            ("profile", "我的"),
            ("today", "今天，慢慢来")
        ]

        for (tab, expectedTitle) in destinations {
            let button = app.buttons["tab.\(tab)"]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "missing tab \(tab)")
            button.tap()

            let title = app.staticTexts["screen.\(tab).title"]
            XCTAssertTrue(title.waitForExistence(timeout: 5), "missing screen \(tab)")
            XCTAssertEqual(title.label, expectedTitle)
        }

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "today"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
