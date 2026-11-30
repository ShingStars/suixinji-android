import Foundation
import Combine
import SuixinjiCore

enum ImageImportError: LocalizedError {
    case invalidImage

    var errorDescription: String? {
        "无法读取这张图片，请换一张 JPEG 或 PNG 试试。"
    }
}

final class AppStore: ObservableObject {
    @Published private(set) var data: AppData
    @Published var errorMessage: String?

    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        let url = fileURL ?? AppStore.defaultFileURL()
        self.fileURL = url

        if ProcessInfo.processInfo.arguments.contains("-uitest-reset") {
            try? FileManager.default.removeItem(at: url)
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder
        self.decoder = JSONDecoder()

        if let raw = try? Data(contentsOf: url),
           let decoded = try? decoder.decode(AppData.self, from: raw) {
            self.data = decoded
        } else {
            self.data = .empty
        }
    }

    static func defaultFileURL() -> URL {
        let base = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        let directory = base.appendingPathComponent("Suixinji", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory.appendingPathComponent("data.json")
    }

    var dataDirectory: URL { fileURL.deletingLastPathComponent() }

    var attachmentsDirectory: URL {
        dataDirectory.appendingPathComponent("attachments", isDirectory: true)
    }

    var today: Day { .today() }

    var elapsedMillis: Int64 {
        Int64((ProcessInfo.processInfo.systemUptime * 1000).rounded())
    }

    func save() {
        do {
            let encoded = try encoder.encode(data)
            try encoded.write(to: fileURL, options: .atomic)
            NotificationScheduler.reschedule(data)
        } catch {
            errorMessage = "保存失败：\(error.localizedDescription)"
        }
    }

    // MARK: - Images

    func importImage(_ data: Data) throws -> String {
        guard let jpeg = ImageSupport.jpegData(from: data) else {
            throw ImageImportError.invalidImage
        }
        try FileManager.default.createDirectory(
            at: attachmentsDirectory,
            withIntermediateDirectories: true
        )
        let name = "\(UUID().uuidString.lowercased()).jpg"
        try jpeg.write(
            to: attachmentsDirectory.appendingPathComponent(name),
            options: .atomic
        )
        return name
    }

    func imageURL(for name: String) -> URL {
        attachmentsDirectory.appendingPathComponent(name)
    }

    func imageData(for name: String) -> Data? {
        guard !name.isEmpty else { return nil }
        return try? Data(contentsOf: imageURL(for: name))
    }

    // MARK: - Backup

    func makeBackup(password: String) throws -> Data {
        var names = Set(data.diaries.flatMap(\.images))
        if let avatar = data.settings.avatar {
            names.insert(avatar)
        }
        var images: [String: Data] = [:]
        for name in names {
            let url = attachmentsDirectory.appendingPathComponent(name)
            guard let bytes = try? Data(contentsOf: url) else {
                throw BackupError.validation("图片文件缺失：\(name)")
            }
            images[name] = bytes
        }
        return try BackupService.makeEncryptedBackup(data: data, images: images, password: password)
    }

    func restoreBackup(_ encrypted: Data, password: String) throws {
        let (restored, images, _) = try BackupService.restore(encrypted: encrypted, password: password)
        let manager = FileManager.default
        try? manager.createDirectory(
            at: attachmentsDirectory,
            withIntermediateDirectories: true
        )
        for (name, bytes) in images {
            try bytes.write(
                to: attachmentsDirectory.appendingPathComponent(name),
                options: .atomic
            )
        }
        data = restored
        save()
    }

    // MARK: - Events

    func upsertEvent(_ event: Event) {
        if let index = data.events.firstIndex(where: { $0.id == event.id }) {
            data.events[index] = event
        } else {
            data.events.append(event)
        }
        save()
    }

    func deleteEvent(_ event: Event) {
        data.events.removeAll { $0.id == event.id }
        data.occurrences.removeAll { $0.ownerId == event.id }
        save()
    }

    // MARK: - Diary

    func upsertDiary(_ diary: Diary) {
        var copy = diary
        copy.updatedAt = nowMillis()
        if let index = data.diaries.firstIndex(where: { $0.id == diary.id }) {
            data.diaries[index] = copy
        } else {
            data.diaries.append(copy)
        }
        save()
    }

    func deleteDiary(_ diary: Diary) {
        data.diaries.removeAll { $0.id == diary.id }
        save()
    }

    // MARK: - Habits

    func upsertHabit(_ habit: Habit) {
        if let index = data.habits.firstIndex(where: { $0.id == habit.id }) {
            data.habits[index] = habit
        } else {
            data.habits.append(habit)
        }
        save()
    }

    func deleteHabit(_ habit: Habit) {
        data.habits.removeAll { $0.id == habit.id }
        data.habitLogs.removeAll { $0.habitId == habit.id }
        save()
    }

    func toggleHabit(_ habit: Habit, on date: Day) {
        guard date <= today else { return }
        if let created = Day(iso: habit.createdDate), date < created { return }

        if Rules.done(habit, on: date, logs: data.habitLogs) {
            data.habitLogs.removeAll { $0.habitId == habit.id && $0.date == date.iso }
        } else {
            let value = habit.numeric ? habit.target : 1.0
            data.habitLogs.append(
                HabitLog(
                    habitId: habit.id,
                    date: date.iso,
                    value: value,
                    backfill: date < today
                )
            )
        }
        save()
    }

    // MARK: - Agenda

    func agenda(on date: Day) -> [AgendaItem] {
        Rules.agenda(data, on: date)
    }

    func toggleComplete(_ item: AgendaItem) {
        if let index = data.occurrences.firstIndex(where: { $0.id == item.id }) {
            var occurrence = data.occurrences[index]
            occurrence.completed.toggle()
            if !occurrence.completed
                && occurrence.replacement == nil
                && occurrence.movedDate == nil {
                data.occurrences.remove(at: index)
            } else {
                data.occurrences[index] = occurrence
            }
        } else {
            let snapshot: String?
            if let event = item.event {
                snapshot = encode(event)
            } else if let course = item.course {
                snapshot = encode(course)
            } else {
                snapshot = nil
            }
            data.occurrences.append(
                Occurrence(
                    id: item.id,
                    ownerId: item.ownerId,
                    date: item.date,
                    kind: item.kind,
                    completed: true,
                    snapshot: snapshot
                )
            )
        }
        save()
    }

    // MARK: - Terms and courses

    func upsertTerm(_ term: Term) {
        if let index = data.terms.firstIndex(where: { $0.id == term.id }) {
            data.terms[index] = term
        } else {
            data.terms.append(term)
        }
        save()
    }

    func deleteTerm(_ term: Term) {
        data.terms.removeAll { $0.id == term.id }
        let removedCourseIDs = Set(
            data.courses.filter { $0.termId == term.id }.map(\.id)
        )
        data.courses.removeAll { $0.termId == term.id }
        data.occurrences.removeAll { removedCourseIDs.contains($0.ownerId) }
        save()
    }

    func upsertCourse(_ course: Course) {
        if let index = data.courses.firstIndex(where: { $0.id == course.id }) {
            data.courses[index] = course
        } else {
            data.courses.append(course)
        }
        save()
    }

    func deleteCourse(_ course: Course) {
        data.courses.removeAll { $0.id == course.id }
        data.occurrences.removeAll { $0.ownerId == course.id }
        save()
    }

    func courses(in termID: String) -> [Course] {
        data.courses.filter { $0.termId == termID }
    }

    // MARK: - Focus

    func startTimer(mode: String, minutes: Int, title: String = "自由专注", eventId: String? = nil) {
        let seconds = max(60, minutes * 60)
        data.activeTimer = ActiveTimer(
            eventId: eventId,
            title: title.isEmpty ? "自由专注" : title,
            mode: mode,
            duration: seconds,
            remaining: seconds,
            running: true,
            baseElapsed: elapsedMillis
        )
        save()
    }

    func pauseTimer() {
        guard var timer = data.activeTimer, timer.running else { return }
        timer.remaining = Rules.remaining(timer, elapsed: elapsedMillis)
        timer.running = false
        timer.baseElapsed = elapsedMillis
        data.activeTimer = timer
        save()
    }

    func resumeTimer() {
        guard var timer = data.activeTimer, !timer.running else { return }
        timer.baseElapsed = elapsedMillis
        timer.running = true
        data.activeTimer = timer
        save()
    }

    func finishTimer(status: String = "完整") {
        guard let timer = data.activeTimer else { return }
        let remaining = Rules.remaining(timer, elapsed: elapsedMillis)
        let seconds = max(0, timer.duration - remaining)
        data.sessions.append(
            FocusSession(
                eventId: timer.eventId,
                title: timer.title,
                date: today.iso,
                seconds: seconds,
                status: status,
                mode: timer.mode
            )
        )
        data.activeTimer = nil
        save()
    }

    func cancelTimer() {
        data.activeTimer = nil
        save()
    }

    func focusSeconds(on date: Day, mode: String? = nil) -> Int {
        data.sessions
            .filter { $0.date == date.iso && (mode == nil || $0.mode == mode) }
            .reduce(0) { $0 + $1.seconds }
    }

    // MARK: - Settings

    func updateSettings(_ settings: Settings) {
        data.settings = settings
        save()
    }

    func clearError() {
        errorMessage = nil
    }

    private func encode<T: Encodable>(_ value: T) -> String? {
        guard let data = try? encoder.encode(value) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
