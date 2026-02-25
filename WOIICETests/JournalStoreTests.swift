import XCTest
@testable import WOIICE

final class JournalStoreTests: XCTestCase {
    func testAppendAndLoadRoundTrip() throws {
        let tempRoot = FileManager.default.temporaryDirectory.appendingPathComponent("JournalStoreTests-\(UUID().uuidString)")
        let store = JournalStore(baseDirectoryURL: tempRoot)

        let entry = JournalEntry(
            id: UUID(),
            timestamp: "2026-01-01T12:00:00-08:00",
            durationSec: 1.2,
            provider: "Custom",
            endpointHost: "api.example.com",
            frontmostApp: "com.apple.TextEdit",
            text: "hello",
            status: .success,
            error: nil
        )

        try store.append(entry)

        let loaded = store.loadEntries()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.text, "hello")
        XCTAssertEqual(loaded.first?.provider, "Custom")
        XCTAssertEqual(loaded.first?.status, .success)
    }
}
