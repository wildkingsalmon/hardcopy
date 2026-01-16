import Foundation

enum MarkdownWriterError: Error, LocalizedError {
    case failedToWriteFile(String)

    var errorDescription: String? {
        switch self {
        case .failedToWriteFile(let path):
            return "Failed to write file: \(path)"
        }
    }
}

struct MarkdownWriter {
    // MARK: - Transcript Writing

    static func writeTranscript(
        _ transcript: Transcript,
        for recording: Recording
    ) throws -> URL {
        let filename = recording.filename + ".md"
        let url = FileManager.default.hardcopyTranscriptsDirectory
            .appendingPathComponent(filename)

        let content = generateTranscriptMarkdown(transcript, for: recording)

        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            throw MarkdownWriterError.failedToWriteFile(url.path)
        }
    }

    private static func generateTranscriptMarkdown(
        _ transcript: Transcript,
        for recording: Recording
    ) -> String {
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]
        let dateString = dateFormatter.string(from: recording.date)

        let durationString = recording.formattedDuration
        let sourceString = recording.source == .microphone ? "microphone" : "system-audio"

        var markdown = """
        ---
        date: \(dateString)
        duration: "\(durationString)"
        source: \(sourceString)
        words: \(transcript.wordCount)
        ---

        # Transcript - \(formatDisplayDate(recording.date))

        """

        // Add transcript content with timestamps if available
        if !transcript.segments.isEmpty {
            for segment in transcript.segments {
                markdown += "\n\(segment.formattedTimestamp) \(segment.text)\n"
            }
        } else {
            markdown += "\n\(transcript.text)\n"
        }

        return markdown
    }

    // MARK: - Summary Writing

    static func writeSummary(
        _ summary: Summary,
        for recording: Recording,
        linkedTranscript: Transcript
    ) throws -> URL {
        let filename = recording.filename + ".md"
        let url = FileManager.default.hardcopySummariesDirectory
            .appendingPathComponent(filename)

        let content = generateSummaryMarkdown(
            summary,
            for: recording,
            linkedTranscript: linkedTranscript
        )

        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            throw MarkdownWriterError.failedToWriteFile(url.path)
        }
    }

    private static func generateSummaryMarkdown(
        _ summary: Summary,
        for recording: Recording,
        linkedTranscript: Transcript
    ) -> String {
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]
        let dateString = dateFormatter.string(from: recording.date)

        let transcriptFilename = recording.filename

        var markdown = """
        ---
        date: \(dateString)
        template: \(summary.templateUsed)
        transcript: "[[transcripts/\(transcriptFilename)]]"
        ---

        # Summary - \(formatDisplayDate(recording.date))

        > Generated from [[transcripts/\(transcriptFilename)|transcript]]

        """

        markdown += "\n\(summary.content)\n"

        return markdown
    }

    // MARK: - Helpers

    private static func formatDisplayDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}
