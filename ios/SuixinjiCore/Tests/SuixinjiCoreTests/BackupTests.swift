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
            XCTAssertEqual(error as? BackupError, BackupError.wrongPassword)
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
            XCTAssertEqual(error as? BackupError, BackupError.passwordTooShort)
        }
    }

    /// 由 Node/OpenSSL 按 Android 格式生成：SXJ1 头 + PBKDF2-SHA256(600000) + AES-256-GCM(zip)，
    /// 用来证明 iOS 能读取非本实现生成的 Android 备份。
    func testDecodesAndroidGeneratedFixture() throws {
        let base64 = "U1hKMQAAAAEACSfAAAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaG7tSRKKhjcZZujDt+z8MtSP/fJAcvNonBY8kgfC9dfaasLUDnUdaPdWvGUG0zrwftaKujz8sraEZthu4OBdciX/CKL3d1FYhIbeRBxt8VSMkGwiErhoPBFLoKgGzYeT7EH5QvpdMB3QGERbTiYMtIZE9KdCpGHYpUs8+SXj1olVo9il45dKraaAniFMU67o15AWjUBgiNduL3CT5ngzOUAlMDhIoA2YjBqg2L0INTkii0u8/7nVNNs/u31BB9QsaoGfmzP9OtZIZowgThZOV1MQ7hkP82CGuH/usH374/N0Ku6J3rWxX/C6LcPlWkfmGs39oYS1R0kBCRiEdpKjrmhauFRwA8b7+5IV9Ym8N9yjrdyC4UJ4V0owCvB3j+sGV+51l4V4PZHcr/NDOTfUtfRnhJ+Zu6FcdaC42OW8Dmsmesf5423PdEVlYvky1rQeyhNgSP7QhfY0nTkd7OtheYr5P8qrQLtllqImzrW8uxNB/VXPGt3WurUT3iEYpvM15mCWhDpdBLZGXgbhELtPuDw0uXQ60jOu+bUsTr9jaN0rDYRXeeL/RraF44ThDzKm52cKLuE71KBXa4RSkRW9gDYN7GjEYyMGZm2zdV3gxAoPrF6sg2lUxK4aC+0y50QiAvYMtNQpVpOHlyYc3fvVlIHUEZUBEwceLFW1ZDSQzic7bTVfAA+bvfO4Kcl6SM1KVuB/hmOhzTY8vGo8DqDL/gWUuBL31d8LLj1TW8cUKOJhK9QDEbm0DteqWKgGpHbPOWpIItQORmGuAmYPjaj/3l8OJ/eIZONskM80jYHq9468o7+MEhX+tANFkUmzGGApYlG0FrPO6CEOpEJioZYX/whVrWSgII4dpEQIjDLHmynq/nfeUdozg23eM8ywn75FK15azJ+qFHr0jG6jPXBnRcTO0WdqHn9ZXGt/8Wgxr/1YvXlDnKNJ2w1J1iq4QnqeGONE5srk1Vkg2polVp2Nd8qDejZUoMSs3B5AsqnG9D4+OZxMieHo266lqxg54pUK7S4zZIGfwutULEm343/CZf+EAd0cjWiG6O30A9zdsK9gbLxhLCORNpBeNSfYMSlAnzHwaqNTBVs7p4PKqshcWxnv42ObJrqVYT2VmaQCmm0MzZu7PAi8="
        let encrypted = try XCTUnwrap(Data(base64Encoded: base64))
        let (restored, images, manifest) = try BackupService.restore(
            encrypted: encrypted,
            password: "android-password"
        )
        XCTAssertTrue(images.isEmpty)
        XCTAssertEqual(manifest.rows.count, 2)
        XCTAssertEqual(restored.events.count, 1)
        XCTAssertEqual(restored.events.first?.title, "Android 备份日程")
        XCTAssertEqual(restored.events.first?.repeatRule, .never)
        XCTAssertEqual(restored.settings.nickname, "Android 用户")
    }
}
