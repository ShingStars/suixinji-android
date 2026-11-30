import CryptoKit
import Foundation
import Security
import ZIPFoundation

public enum BackupError: LocalizedError, Equatable {
    case passwordTooShort
    case invalidHeader
    case unsupportedVersion
    case wrongPassword
    case invalidArchive(String)
    case tooLarge
    case validation(String)

    public var errorDescription: String? {
        switch self {
        case .passwordTooShort: return "备份密码至少 8 位"
        case .invalidHeader: return "不是随心记备份文件"
        case .unsupportedVersion: return "不支持的备份版本"
        case .wrongPassword: return "备份密码错误或文件已损坏"
        case .invalidArchive(let detail): return "备份内容无效：\(detail)"
        case .tooLarge: return "备份文件超过 1 GB 限制"
        case .validation(let detail): return detail
        }
    }
}

/// 与 Android `BackupCrypto` 完全一致的 `.sxj` 文件格式：
/// magic "SXJ1" + version(1) + iterations(600000) + 16B salt + 12B nonce（40B 头），
/// 头作为 AES-GCM 的 AAD，密文为 zip 明文 + 16B tag。
public enum BackupCrypto {
    public static let magic: [UInt8] = [83, 88, 74, 49]
    public static let version: Int32 = 1
    public static let iterations: Int32 = 600_000
    public static let headerSize = 40
    public static let tagSize = 16

    public static func encrypt(zipData: Data, password: String) throws -> Data {
        guard password.count >= 8 else { throw BackupError.passwordTooShort }
        var salt = Data(count: 16)
        var nonce = Data(count: 12)
        _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 16, $0.baseAddress!) }
        _ = nonce.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 12, $0.baseAddress!) }

        var header = Data(magic)
        header.append(bigEndian: version)
        header.append(bigEndian: iterations)
        header.append(salt)
        header.append(nonce)
        precondition(header.count == headerSize)

        let key = deriveKey(password: password, salt: salt, iterations: Int(iterations))
        let box = try AES.GCM.seal(
            zipData,
            using: key,
            nonce: try AES.GCM.Nonce(data: nonce),
            authenticating: header
        )
        var output = header
        output.append(box.ciphertext)
        output.append(box.tag)
        return output
    }

    public static func decrypt(encrypted: Data, password: String) throws -> Data {
        guard encrypted.count > headerSize + tagSize else { throw BackupError.invalidHeader }
        guard encrypted.count <= 1_073_741_824 else { throw BackupError.tooLarge }
        let header = encrypted.prefix(headerSize)
        var reader = DataReader(header)
        guard let magicBytes = reader.readBytes(4), magicBytes == Data(BackupCrypto.magic) else {
            throw BackupError.invalidHeader
        }
        guard let fileVersion = reader.readInt32(), fileVersion == Self.version else {
            throw BackupError.unsupportedVersion
        }
        guard let iterations = reader.readInt32(), iterations == Self.iterations else {
            throw BackupError.unsupportedVersion
        }
        guard let salt = reader.readBytes(16), let nonce = reader.readBytes(12) else {
            throw BackupError.invalidHeader
        }

        let body = encrypted.dropFirst(headerSize)
        let ciphertext = body.dropLast(tagSize)
        let tag = body.suffix(tagSize)
        let key = deriveKey(password: password, salt: salt, iterations: Int(iterations))
        do {
            let box = try AES.GCM.SealedBox(
                nonce: try AES.GCM.Nonce(data: nonce),
                ciphertext: ciphertext,
                tag: tag
            )
            return try AES.GCM.open(box, using: key, authenticating: header)
        } catch {
            throw BackupError.wrongPassword
        }
    }

    /// PBKDF2-HMAC-SHA256，与 Java `PBKDF2WithHmacSHA256` 的 32 字节输出一致。
    public static func deriveKey(password: String, salt: Data, iterations: Int) -> SymmetricKey {
        let passwordKey = SymmetricKey(data: Data(password.utf8))
        var block = salt
        block.append(contentsOf: [0, 0, 0, 1])
        var u = Data(HMAC<SHA256>.authenticationCode(for: block, using: passwordKey))
        var result = u
        if iterations > 1 {
            for _ in 1..<iterations {
                u = Data(HMAC<SHA256>.authenticationCode(for: u, using: passwordKey))
                for index in result.indices {
                    result[index] ^= u[index]
                }
            }
        }
        return SymmetricKey(data: result.prefix(32))
    }
}

public struct BackupManifest: Codable, Sendable {
    public var formatVersion: Int
    public var createdAt: Int64
    public var rows: [StoredRow]

    public init(formatVersion: Int = 1, createdAt: Int64 = nowMillis(), rows: [StoredRow]) {
        self.formatVersion = formatVersion
        self.createdAt = createdAt
        self.rows = rows
    }
}

public struct BackupBundle: Sendable {
    public var manifest: BackupManifest
    public var images: [String: Data]
}

public enum BackupService {
    static let maxRows = 200_000
    static let maxImageBytes = 32 * 1024 * 1024
    static let imageNamePattern = try! NSRegularExpression(pattern: "^[a-f0-9-]{36}\\.jpg$")

    public static func makeEncryptedBackup(
        data: AppData,
        images: [String: Data] = [:],
        password: String,
        now: Date = Date()
    ) throws -> Data {
        let bundle = try makeBundle(data: data, images: images, now: now)
        let zip = try makeZip(bundle)
        return try BackupCrypto.encrypt(zipData: zip, password: password)
    }

    public static func restore(encrypted: Data, password: String) throws -> (AppData, [String: Data], BackupManifest) {
        let zip = try BackupCrypto.decrypt(encrypted: encrypted, password: password)
        let bundle = try readZip(zip)
        let data = try decode(bundle)
        return (data, bundle.images, bundle.manifest)
    }

    public static func makeBundle(data: AppData, images: [String: Data], now: Date) throws -> BackupBundle {
        var rows: [StoredRow] = []
        func add<T: Encodable>(_ kind: String, _ value: T, id: String) throws {
            let payload = try JSONEncoder().encode(value)
            guard let string = String(data: payload, encoding: .utf8) else {
                throw BackupError.invalidArchive("无法编码 \(kind)")
            }
            rows.append(StoredRow(id: id, kind: kind, payload: string, deletedAt: nil))
        }

        for event in data.events { try add("event", event, id: event.id) }
        for diary in data.diaries { try add("diary", diary, id: diary.id) }
        for habit in data.habits { try add("habit", habit, id: habit.id) }
        for log in data.habitLogs { try add("habitlog", log, id: log.id) }
        for term in data.terms { try add("term", term, id: term.id) }
        for course in data.courses { try add("course", course, id: course.id) }
        for occurrence in data.occurrences { try add("occurrence", occurrence, id: occurrence.id) }
        for session in data.sessions { try add("focus", session, id: session.id) }
        try add("settings", data.settings, id: "settings")

        var referenced = Set<String>()
        data.diaries.forEach { referenced.formUnion($0.images) }
        if let avatar = data.settings.avatar { referenced.insert(avatar) }
        var imageFiles: [String: Data] = [:]
        for name in referenced {
            if let bytes = images[name] { imageFiles[name] = bytes }
        }

        return BackupBundle(
            manifest: BackupManifest(
                formatVersion: 1,
                createdAt: Int64(now.timeIntervalSince1970 * 1000),
                rows: rows
            ),
            images: imageFiles
        )
    }

    public static func decode(_ bundle: BackupBundle) throws -> AppData {
        let manifest = bundle.manifest
        guard manifest.formatVersion == 1 else { throw BackupError.unsupportedVersion }
        guard manifest.rows.count <= maxRows else { throw BackupError.tooLarge }
        guard Set(manifest.rows.map(\.id)).count == manifest.rows.count else {
            throw BackupError.validation("备份记录 ID 重复")
        }

        var events: [Event] = []
        var diaries: [Diary] = []
        var habits: [Habit] = []
        var logs: [HabitLog] = []
        var terms: [Term] = []
        var courses: [Course] = []
        var occurrences: [Occurrence] = []
        var sessions: [FocusSession] = []
        var settings: Settings?

        let decoder = JSONDecoder()
        for row in manifest.rows {
            if row.deletedAt != nil { continue }
            let payload = Data(row.payload.utf8)
            switch row.kind {
            case "event":
                var value = try decodeValue(Event.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.date)
                events.append(value)
            case "diary":
                var value = try decodeValue(Diary.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.date)
                for image in value.images {
                    guard isValidImageName(image), bundle.images[image] != nil else {
                        throw BackupError.validation("图片附件不完整")
                    }
                }
                diaries.append(value)
            case "habit":
                var value = try decodeValue(Habit.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.createdDate)
                habits.append(value)
            case "habitlog":
                var value = try decodeValue(HabitLog.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.date)
                logs.append(value)
            case "term":
                var value = try decodeValue(Term.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.startDate)
                terms.append(value)
            case "course":
                var value = try decodeValue(Course.self, payload, decoder, row)
                value.id = row.id
                courses.append(value)
            case "occurrence":
                var value = try decodeValue(Occurrence.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.date)
                if let moved = value.movedDate { try validateDay(moved) }
                if value.kind == "event" {
                    if let snapshot = value.snapshot {
                        _ = try decodeValue(Event.self, Data(snapshot.utf8), decoder, row)
                    }
                    if let replacement = value.replacement {
                        _ = try decodeValue(Event.self, Data(replacement.utf8), decoder, row)
                    }
                } else if value.kind == "course", let replacement = value.replacement {
                    _ = try decodeValue(Course.self, Data(replacement.utf8), decoder, row)
                }
                occurrences.append(value)
            case "focus":
                var value = try decodeValue(FocusSession.self, payload, decoder, row)
                value.id = row.id
                try validateDay(value.date)
                sessions.append(value)
            case "settings":
                var value = try decodeValue(Settings.self, payload, decoder, row)
                guard row.id == "settings" else { throw BackupError.validation("设置记录 ID 错误") }
                if let avatar = value.avatar {
                    guard isValidImageName(avatar), bundle.images[avatar] != nil else {
                        throw BackupError.validation("头像附件不完整")
                    }
                }
                value.avatar = value.avatar
                settings = value
            case "timer":
                continue
            default:
                continue
            }
        }

        let habitIds = Set(habits.map(\.id))
        guard logs.allSatisfy({ habitIds.contains($0.habitId) }) else {
            throw BackupError.validation("打卡记录缺少对应习惯")
        }
        let termIds = Set(terms.map(\.id))
        guard courses.allSatisfy({ termIds.contains($0.termId) }) else {
            throw BackupError.validation("课程缺少对应学期")
        }
        guard Set(diaries.flatMap(\.images)).isSubset(of: Set(bundle.images.keys)) else {
            throw BackupError.validation("图片附件不完整")
        }

        return AppData(
            events: events,
            diaries: diaries,
            habits: habits,
            habitLogs: logs,
            terms: terms,
            courses: courses,
            occurrences: occurrences,
            sessions: sessions,
            activeTimer: nil,
            settings: settings ?? Settings()
        )
    }

    // MARK: - ZIP

    static func makeZip(_ bundle: BackupBundle) throws -> Data {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("suixinji-\(UUID().uuidString).zip")
        defer { try? FileManager.default.removeItem(at: url) }
        let manifestData = try JSONEncoder().encode(bundle.manifest)

        let archive = try Archive(url: url, accessMode: .create)
        try archive.addEntry(
            with: "manifest.json",
            type: .file,
            uncompressedSize: Int64(manifestData.count),
            modificationDate: Date(),
            permissions: nil,
            compressionMethod: .deflate,
            bufferSize: 16 * 1024,
            progress: nil
        ) { position, size in
            let start = Int(position)
            let end = min(start + size, manifestData.count)
            return manifestData.subdata(in: start..<end)
        }
        for (name, bytes) in bundle.images.sorted(by: { $0.key < $1.key }) {
            guard isValidImageName(name) else { throw BackupError.validation("图片名称无效") }
            guard bytes.count <= maxImageBytes else { throw BackupError.tooLarge }
            try archive.addEntry(
                with: "images/\(name)",
                type: .file,
                uncompressedSize: Int64(bytes.count),
                modificationDate: Date(),
                permissions: nil,
                compressionMethod: .deflate,
                bufferSize: 16 * 1024,
                progress: nil
            ) { position, size in
                let start = Int(position)
                let end = min(start + size, bytes.count)
                return bytes.subdata(in: start..<end)
            }
        }
        return try Data(contentsOf: url)
    }

    static func readZip(_ zip: Data) throws -> BackupBundle {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("suixinji-read-\(UUID().uuidString).zip")
        defer { try? FileManager.default.removeItem(at: url) }
        try zip.write(to: url, options: .atomic)

        let archive = try Archive(url: url, accessMode: .read)
        var manifestData: Data?
        var images: [String: Data] = [:]
        for entry in archive {
            if entry.type != .file { continue }
            if entry.path == "manifest.json" {
                var data = Data()
                _ = try archive.extract(entry) { data.append($0) }
                manifestData = data
            } else if entry.path.hasPrefix("images/") {
                let name = String(entry.path.dropFirst("images/".count))
                guard isValidImageName(name) else {
                    throw BackupError.validation("备份含非法附件路径")
                }
                guard entry.uncompressedSize <= UInt32(maxImageBytes) else { throw BackupError.tooLarge }
                var data = Data()
                _ = try archive.extract(entry) { data.append($0) }
                images[name] = data
            }
        }
        guard let manifestData else { throw BackupError.invalidArchive("缺少 manifest.json") }
        let manifest = try JSONDecoder().decode(BackupManifest.self, from: manifestData)
        return BackupBundle(manifest: manifest, images: images)
    }

    // MARK: - Helpers

    static func decodeValue<T: Decodable>(
        _ type: T.Type,
        _ data: Data,
        _ decoder: JSONDecoder,
        _ row: StoredRow
    ) throws -> T {
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw BackupError.validation("\(row.kind) 记录格式错误")
        }
    }

    static func validateDay(_ value: String) throws {
        guard Day(iso: value) != nil else { throw BackupError.validation("日期格式错误：\(value)") }
    }

    static func isValidImageName(_ name: String) -> Bool {
        let range = NSRange(name.startIndex..<name.endIndex, in: name)
        return imageNamePattern.firstMatch(in: name, range: range) != nil
    }
}

private struct DataReader {
    private let data: Data
    private var offset = 0

    init(_ data: Data) { self.data = data }

    mutating func readBytes(_ count: Int) -> Data? {
        guard offset + count <= data.count else { return nil }
        defer { offset += count }
        return data.subdata(in: offset..<(offset + count))
    }

    mutating func readInt32() -> Int32? {
        guard let bytes = readBytes(4) else { return nil }
        return bytes.reduce(0) { ($0 << 8) | Int32($1) }
    }
}

private extension Data {
    mutating func append(bigEndian value: Int32) {
        var big = value.bigEndian
        withUnsafeBytes(of: &big) { append(contentsOf: $0) }
    }
}
