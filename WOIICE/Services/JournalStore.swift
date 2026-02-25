import Foundation
import AppKit

final class JournalStore {
    enum JournalError: Error {
        case cannotEncode
    }

    private let fileManager: FileManager
    private let baseDirectoryURL: URL?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private let queue = DispatchQueue(label: "com.example.WOIICE.journal", qos: .utility)

    init(fileManager: FileManager = .default, baseDirectoryURL: URL? = nil) {
        self.fileManager = fileManager
        self.baseDirectoryURL = baseDirectoryURL
        encoder.outputFormatting = []
    }

    var journalFileURL: URL {
        let root = baseDirectoryURL ?? fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let directory = root.appendingPathComponent("com.example.WOIICE", isDirectory: true)
        return directory.appendingPathComponent("journal.ndjson", isDirectory: false)
    }

    func append(_ entry: JournalEntry) throws {
        try queue.sync {
            try ensureDirectoryExists()
            let fileURL = journalFileURL
            if !fileManager.fileExists(atPath: fileURL.path) {
                fileManager.createFile(atPath: fileURL.path, contents: nil)
            }

            guard let encoded = try? encoder.encode(entry) else {
                throw JournalError.cannotEncode
            }

            guard let handle = try? FileHandle(forWritingTo: fileURL) else {
                throw CocoaError(.fileWriteUnknown)
            }
            defer { try? handle.close() }

            try handle.seekToEnd()
            try handle.write(contentsOf: encoded)
            try handle.write(contentsOf: Data([0x0A]))
        }
    }

    func loadEntries() -> [JournalEntry] {
        queue.sync {
            let fileURL = journalFileURL
            guard let data = try? Data(contentsOf: fileURL), !data.isEmpty,
                  let content = String(data: data, encoding: .utf8) else {
                return []
            }

            let lines = content.split(whereSeparator: \ .isNewline)
            var entries: [JournalEntry] = []
            entries.reserveCapacity(lines.count)

            for line in lines {
                guard let lineData = String(line).data(using: .utf8),
                      let entry = try? decoder.decode(JournalEntry.self, from: lineData) else {
                    continue
                }
                entries.append(entry)
            }

            return entries.reversed()
        }
    }

    func makeEntry(
        durationSec: Double,
        provider: String,
        endpointHost: String?,
        text: String,
        status: JournalEntry.Status,
        error: String?
    ) -> JournalEntry {
        JournalEntry(
            id: UUID(),
            timestamp: Self.timestampFormatter.string(from: Date()),
            durationSec: durationSec,
            provider: provider,
            endpointHost: endpointHost,
            frontmostApp: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            text: text,
            status: status,
            error: error
        )
    }

    private func ensureDirectoryExists() throws {
        let directory = journalFileURL.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
        return formatter
    }()
}
