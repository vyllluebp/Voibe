import XCTest
@testable import WOIICE

final class TranscriptionResponseParserTests: XCTestCase {
    func testExtractsSimplePath() throws {
        let json = "{\"text\":\"hello\"}".data(using: .utf8)!
        let result = try TranscriptionResponseParser.extractText(from: json, mode: .jsonKeyPath, keyPath: "text")
        XCTAssertEqual(result, "hello")
    }

    func testExtractsDottedPath() throws {
        let json = "{\"data\":{\"text\":\"hello\"}}".data(using: .utf8)!
        let result = try TranscriptionResponseParser.extractText(from: json, mode: .jsonKeyPath, keyPath: "data.text")
        XCTAssertEqual(result, "hello")
    }

    func testExtractsPlainTextResponse() throws {
        let text = "hello world".data(using: .utf8)!
        let result = try TranscriptionResponseParser.extractText(from: text, mode: .plainText, keyPath: "")
        XCTAssertEqual(result, "hello world")
    }
}
