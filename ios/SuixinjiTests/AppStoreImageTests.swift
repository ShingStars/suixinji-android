import XCTest
import UIKit
@testable import Suixinji
import SuixinjiCore

final class AppStoreImageTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SuixinjiTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let directory {
            try? FileManager.default.removeItem(at: directory)
        }
    }

    func testImportImageResizesAndRoundTripsThroughBackup() throws {
        let store = AppStore(fileURL: directory.appendingPathComponent("data.json"))
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: 3000, height: 1200),
            format: format
        )
        let image = renderer.image { context in
            context.cgContext.setFillColor(UIColor.systemGreen.cgColor)
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 3000, height: 1200))
        }
        let original = try XCTUnwrap(image.jpegData(compressionQuality: 0.95))

        let name = try store.importImage(original)
        XCTAssertFalse(name.isEmpty)
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.imageURL(for: name).path))

        let imported = try XCTUnwrap(store.imageData(for: name))
        let decoded = try XCTUnwrap(UIImage(data: imported))
        XCTAssertLessThanOrEqual(max(decoded.size.width, decoded.size.height), 2400)

        var diary = Diary()
        diary.title = "有照片的日记"
        diary.body = "测试备份是否携带图片"
        diary.images = [name]
        store.upsertDiary(diary)

        let backup = try store.makeBackup(password: "suixinji-test")
        let restored = AppStore(fileURL: directory.appendingPathComponent("restored.json"))
        try restored.restoreBackup(backup, password: "suixinji-test")

        XCTAssertEqual(restored.data.diaries.count, 1)
        XCTAssertEqual(restored.data.diaries.first?.images, [name])
        XCTAssertNotNil(restored.imageData(for: name))
    }

    func testRejectsNonImageData() {
        let store = AppStore(fileURL: directory.appendingPathComponent("data.json"))
        XCTAssertThrowsError(try store.importImage(Data("not an image".utf8)))
    }
}
