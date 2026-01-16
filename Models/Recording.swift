import Foundation

struct Recording: Identifiable, Codable {
    let id: UUID
    let audioURL: URL
    let date: Date
    let duration: TimeInterval
    let source: InputSource
    var title: String?

    var transcriptURL: URL?
    var summaryURL: URL?

    // MARK: - Computed Properties

    var displayName: String {
        if let title = title, !title.isEmpty {
            return title
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, HH:mm"
        return formatter.string(from: date)
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var formattedDuration: String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    var filename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        return formatter.string(from: date)
    }

    var hasTranscript: Bool {
        transcriptURL != nil
    }

    var hasSummary: Bool {
        summaryURL != nil
    }
}
