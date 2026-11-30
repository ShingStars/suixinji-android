import XCTest
@testable import SuixinjiCore

final class BackupTests: XCTestCase {
    func testEncryptedBackupRoundTrip() throws {
        let event = Event(
            id: "event-1",
            title: "备份测试日程",
            note: "note",
            date: "2026-11-30",
            start: "09:00",
            end: "10:00",
            category: "学习",
            color: 2,
            repeatRule: .weekly,
            weekdays: [1, 3],
            repeatUntil: "2026-12-31",
            reminder: 15
        )
        let diary = Diary(
            id: "diary-1",
            date: "2026-11-29",
            title: "备份日记",
            body: "今天很好",
            mood: "开心",
            tags: "生活,测试"
        )
        let habit = Habit(
            id: "habit-1",
            title: "喝水",
            numeric: true,
            target: 8,
            unit: "杯",
            frequency: .daily,
            createdDate: "2026-11-01"
        )
        let log = HabitLog(id: "log-1", habitId: habit.id, date: "2026-11-30", value: 3)
        let term = Term(id: "term-1", title: "2026 秋", startDate: "2026-09-01", weeks: 20)
        let course = Course(
            id: "course-1",
            termId: term.id,
            title: "高等数学",
            teacher: "张老师",
            room: "A101",
            weekday: 2,
            fromSlot: 1,
            toSlot: 2,
            weeks: [1, 2, 3]
        )
        let snapshot = String(data: try JSONEncoder().encode(event), encoding: .utf8)
        let occurrence = Occurrence(
            id: "occurrence-1",
            ownerId: event.id,
            date: "2026-11-30",
            completed: true,
            snapshot: snapshot
        )
        let session = FocusSession(
            id: "focus-1",
            title: "自由专注",
            date: "2026-11-30",
            seconds: 1500
        )
        var settings = Settings()
        settings.nickname = "测试者"
        settings.focusMinutes = 40

        let data = AppData(
            events: [event],
            diaries: [diary],
            habits: [habit],
            habitLogs: [log],
            terms: [term],
            courses: [course],
            occurrences: [occurrence],
            sessions: [session],
            settings: settings
        )

        let encrypted = try BackupService.makeEncryptedBackup(
            data: data,
            password: "test-password-123",
            now: Date(timeIntervalSince1970: 1_800_000_000)
        )

        XCTAssertEqual(Array(encrypted.prefix(4)), [83, 88, 74, 49])
        XCTAssertGreaterThan(encrypted.count, BackupCrypto.headerSize + BackupCrypto.tagSize)

        let (restored, images, manifest) = try BackupService.restore(
            encrypted: encrypted,
            password: "test-password-123"
        )
        XCTAssertTrue(images.isEmpty)
        XCTAssertEqual(manifest.formatVersion, 1)
        XCTAssertEqual(restored.events.first?.title, "备份测试日程")
        XCTAssertEqual(restored.events.first?.repeatRule, .weekly)
        XCTAssertEqual(restored.events.first?.weekdays, [1, 3])
        XCTAssertEqual(restored.diaries.first?.tags, "生活,测试")
        XCTAssertEqual(restored.habits.first?.target, 8)
        XCTAssertEqual(restored.habitLogs.first?.value, 3)
        XCTAssertEqual(restored.courses.first?.weeks, [1, 2, 3])
        XCTAssertEqual(restored.occurrences.first?.completed, true)
        XCTAssertEqual(restored.sessions.first?.seconds, 1500)
        XCTAssertEqual(restored.settings.nickname, "测试者")
        XCTAssertEqual(restored.settings.focusMinutes, 40)
        XCTAssertNil(restored.activeTimer)
    }

    func testWrongPasswordFails() throws {
        let encrypted = try BackupService.makeEncryptedBackup(
            data: AppData(),
            password: "correct-password"
        )
        XCTAssertThrowsError(try BackupCrypto.decrypt(encrypted: encrypted, password: "wrong-password")) { error in
            XCTAssertEqual(error as? BackupError, .wrongPassword)
        }
    }

    func testTamperedPayloadFails() throws {
        var encrypted = try BackupService.makeEncryptedBackup(
            data: AppData(),
            password: "correct-password"
        )
        encrypted[encrypted.count - 1] ^= 0xFF
        XCTAssertThrowsError(try BackupCrypto.decrypt(encrypted: encrypted, password: "correct-password"))
    }

    func testShortPasswordRejected() {
        XCTAssertThrowsError(try BackupCrypto.encrypt(zipData: Data(), password: "1234567")) { error in
            XCTAssertEqual(error as? BackupError, .passwordTooShort)
        }
    }
}
