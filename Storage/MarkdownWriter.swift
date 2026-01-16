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
        for recording: Recording,
        customTitle: String? = nil
    ) throws -> URL {
        // Use custom title for folder/filename, otherwise use date
        let safeTitle = sanitizeFilename(customTitle ?? recording.filename)

        // Create folder for this recording under notes/
        let folderURL = FileManager.default.hardcopyNotesDirectory
            .appendingPathComponent(safeTitle)

        try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

        // Create transcript file: "Title - Transcript.md"
        let filename = "\(safeTitle) - Transcript.md"
        let url = folderURL.appendingPathComponent(filename)

        let content = generateTranscriptMarkdown(transcript, for: recording, customTitle: customTitle)

        do {
            try content.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            throw MarkdownWriterError.failedToWriteFile(url.path)
        }
    }

    private static func sanitizeFilename(_ name: String) -> String {
        name.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .replacingOccurrences(of: "\\", with: "-")
    }

    private static func generateTranscriptMarkdown(
        _ transcript: Transcript,
        for recording: Recording,
        customTitle: String? = nil
    ) -> String {
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]
        let dateString = dateFormatter.string(from: recording.date)

        let durationString = recording.formattedDuration
        let sourceString = recording.source == .microphone ? "microphone" : "system-audio"
        let title = customTitle ?? "Transcript - \(formatDisplayDate(recording.date))"

        var markdown = """
        ---
        date: \(dateString)
        duration: "\(durationString)"
        source: \(sourceString)
        words: \(transcript.wordCount)
        ---

        # \(title)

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
        linkedTranscript: Transcript,
        customTitle: String? = nil
    ) throws -> URL {
        // Use same folder as transcript
        let safeTitle = sanitizeFilename(customTitle ?? recording.title ?? recording.filename)

        let folderURL = FileManager.default.hardcopyNotesDirectory
            .appendingPathComponent(safeTitle)

        // Ensure folder exists
        try? FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

        // Create summary file: "Title - Summary.md"
        let filename = "\(safeTitle) - Summary.md"
        let url = folderURL.appendingPathComponent(filename)

        let content = generateSummaryMarkdown(
            summary,
            for: recording,
            linkedTranscript: linkedTranscript,
            customTitle: customTitle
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
        linkedTranscript: Transcript,
        customTitle: String? = nil
    ) -> String {
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime]
        let dateString = dateFormatter.string(from: recording.date)

        let title = customTitle ?? recording.title ?? recording.filename
        let safeTitle = sanitizeFilename(title)
        let transcriptLink = "\(safeTitle) - Transcript"

        var markdown = """
        ---
        date: \(dateString)
        template: \(summary.templateUsed)
        transcript: "[[\(transcriptLink)]]"
        ---

        # \(title) - Summary

        > Generated from [[\(transcriptLink)|transcript]]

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
