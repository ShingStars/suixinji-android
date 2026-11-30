import XCTest
@testable import Suixinji

final class AppTabTests: XCTestCase {
    func testAllTabsAndTitles() {
        XCTAssertEqual(AppTab.allCases.count, 5)
        XCTAssertEqual(
            AppTab.allCases.map(\.title),
            ["今天", "日历", "记录", "专注", "我的"]
        )
        XCTAssertEqual(
            AppTab.allCases.map(\.rawValue),
            ["today", "calendar", "records", "focus", "profile"]
        )
    }

    func testEveryTabHasASymbol() {
        for tab in AppTab.allCases {
            XCTAssertFalse(tab.symbol.isEmpty, "\(tab.rawValue) has no symbol")
        }
    }
}
