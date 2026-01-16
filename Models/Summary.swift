import Foundation

struct Summary: Codable {
    let id: UUID
    let date: Date
    let templateUsed: String
    let content: String
    let linkedTranscriptFilename: String?

    var wordCount: Int {
        content.split(separator: " ").count
    }
}
