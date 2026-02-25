import Foundation

struct JournalEntry: Identifiable, Codable, Equatable {
    enum Status: String, Codable {
        case success
        case error
    }

    var id: UUID
    var timestamp: String
    var durationSec: Double
    var provider: String
    var endpointHost: String?
    var frontmostApp: String?
    var text: String
    var status: Status
    var error: String?
}
