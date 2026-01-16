import Foundation

struct Transcript: Codable {
    let id: UUID
    let date: Date
    let duration: TimeInterval
    let source: InputSource
    let text: String
    let segments: [TranscriptSegment]

    var wordCount: Int {
        text.split(separator: " ").count
    }
}

struct TranscriptSegment: Codable {
    let startTime: TimeInterval
    let endTime: TimeInterval
    let text: String

    var formattedTimestamp: String {
        let startMinutes = Int(startTime) / 60
        let startSeconds = Int(startTime) % 60
        return String(format: "[%02d:%02d]", startMinutes, startSeconds)
    }
}

extension Transcript {
    var formattedText: String {
        if segments.isEmpty {
            return text
        }

        return segments.map { segment in
            "\(segment.formattedTimestamp) \(segment.text)"
        }.joined(separator: "\n\n")
    }

    var plainText: String {
        if segments.isEmpty {
            return text
        }
        return segments.map(\.text).joined(separator: " ")
    }
}
