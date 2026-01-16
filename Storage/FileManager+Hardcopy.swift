import Foundation

extension FileManager {
    // MARK: - Directory Paths

    var hardcopyDirectory: URL {
        let customPath = SettingsStore.shared.storageLocation
        if let customPath = customPath, !customPath.isEmpty {
            return URL(fileURLWithPath: customPath)
        }
        return homeDirectoryForCurrentUser.appendingPathComponent("Hardcopy")
    }

    var hardcopyRecordingsDirectory: URL {
        hardcopyDirectory.appendingPathComponent("recordings")
    }

    var hardcopyTranscriptsDirectory: URL {
        hardcopyDirectory.appendingPathComponent("transcripts")
    }

    var hardcopySummariesDirectory: URL {
        hardcopyDirectory.appendingPathComponent("summaries")
    }

    var hardcopyTemplatesDirectory: URL {
        hardcopyDirectory.appendingPathComponent("templates")
    }

    // MARK: - Setup

    func setupHardcopyDirectories() {
        let directories = [
            hardcopyDirectory,
            hardcopyRecordingsDirectory,
            hardcopyTranscriptsDirectory,
            hardcopySummariesDirectory,
            hardcopyTemplatesDirectory
        ]

        for directory in directories {
            if !fileExists(atPath: directory.path) {
                do {
                    try createDirectory(at: directory, withIntermediateDirectories: true)
                } catch {
                    print("Failed to create directory \(directory): \(error)")
                }
            }
        }
    }

    // MARK: - Templates

    func copyDefaultTemplatesIfNeeded() {
        let templatesDir = hardcopyTemplatesDirectory

        // Check if templates already exist
        let existingTemplates = (try? contentsOfDirectory(at: templatesDir, includingPropertiesForKeys: nil))?.filter { $0.pathExtension == "md" } ?? []

        if !existingTemplates.isEmpty {
            return
        }

        // Copy default templates
        let defaultTemplates = [
            ("meeting", DefaultTemplates.meeting),
            ("interview", DefaultTemplates.interview),
            ("lecture", DefaultTemplates.lecture),
            ("brainstorm", DefaultTemplates.brainstorm),
            ("general", DefaultTemplates.general)
        ]

        for (name, content) in defaultTemplates {
            let templateURL = templatesDir.appendingPathComponent("\(name).md")
            do {
                try content.write(to: templateURL, atomically: true, encoding: .utf8)
            } catch {
                print("Failed to write template \(name): \(error)")
            }
        }
    }

    func loadTemplates() -> [Template] {
        let templatesDir = hardcopyTemplatesDirectory

        guard let files = try? contentsOfDirectory(at: templatesDir, includingPropertiesForKeys: [.contentModificationDateKey]) else {
            return [Template.defaultTemplate]
        }

        let templates = files
            .filter { $0.pathExtension == "md" }
            .compactMap { url -> Template? in
                guard let content = try? String(contentsOf: url, encoding: .utf8) else {
                    return nil
                }

                let name = url.deletingPathExtension().lastPathComponent
                    .replacingOccurrences(of: "-", with: " ")
                    .replacingOccurrences(of: "_", with: " ")
                    .capitalized

                return Template(
                    id: url.lastPathComponent,
                    name: name,
                    content: content,
                    fileURL: url
                )
            }
            .sorted { $0.name < $1.name }

        return templates.isEmpty ? [Template.defaultTemplate] : templates
    }

    // MARK: - Recordings

    func loadRecentRecordings() -> [Recording] {
        let transcriptsDir = hardcopyTranscriptsDirectory

        guard let files = try? contentsOfDirectory(
            at: transcriptsDir,
            includingPropertiesForKeys: [.contentModificationDateKey, .creationDateKey]
        ) else {
            return []
        }

        let recordings = files
            .filter { $0.pathExtension == "md" }
            .compactMap { url -> Recording? in
                let filename = url.deletingPathExtension().lastPathComponent
                let audioFilename = filename + ".m4a"
                let audioURL = hardcopyRecordingsDirectory.appendingPathComponent(audioFilename)

                // Parse date from filename (YYYY-MM-DD_HH-MM-SS)
                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"

                // Extract date part from filename
                let datePart = String(filename.prefix(19))
                let date = dateFormatter.date(from: datePart) ?? Date()

                // Try to get duration from frontmatter
                var duration: TimeInterval = 0
                if let content = try? String(contentsOf: url, encoding: .utf8) {
                    duration = parseDurationFromFrontmatter(content)
                }

                return Recording(
                    id: UUID(),
                    audioURL: audioURL,
                    date: date,
                    duration: duration,
                    source: .microphone,
                    transcriptURL: url,
                    summaryURL: findSummary(for: filename)
                )
            }
            .sorted { $0.date > $1.date }

        return Array(recordings.prefix(20))
    }

    private func findSummary(for transcriptFilename: String) -> URL? {
        let summaryURL = hardcopySummariesDirectory.appendingPathComponent(transcriptFilename + ".md")
        return fileExists(atPath: summaryURL.path) ? summaryURL : nil
    }

    private func parseDurationFromFrontmatter(_ content: String) -> TimeInterval {
        // Look for duration: "MM:SS" in frontmatter
        guard let frontmatterEnd = content.range(of: "---", range: content.index(content.startIndex, offsetBy: 3)..<content.endIndex) else {
            return 0
        }

        let frontmatter = String(content[..<frontmatterEnd.lowerBound])

        guard let durationLine = frontmatter.split(separator: "\n").first(where: { $0.hasPrefix("duration:") }) else {
            return 0
        }

        let durationValue = durationLine
            .replacingOccurrences(of: "duration:", with: "")
            .trimmingCharacters(in: .whitespaces)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\""))

        let parts = durationValue.split(separator: ":")
        guard parts.count == 2,
              let minutes = Int(parts[0]),
              let seconds = Int(parts[1]) else {
            return 0
        }

        return TimeInterval(minutes * 60 + seconds)
    }
}

// MARK: - Default Templates

enum DefaultTemplates {
    static let meeting = """
You are a professional meeting summarizer. Given the transcript of a meeting, create a comprehensive summary that includes:

1. **Meeting Overview**: Brief description of what the meeting was about
2. **Attendees**: List participants if mentioned
3. **Key Discussion Points**: Main topics discussed
4. **Decisions Made**: Any decisions that were reached
5. **Action Items**: Tasks assigned with owners if mentioned
6. **Next Steps**: Follow-up items or future meeting plans

Keep the summary concise but thorough. Use bullet points for readability.
"""

    static let interview = """
You are an expert interview summarizer. Given the transcript of an interview, create a summary that includes:

1. **Interview Overview**: Role/position discussed, interviewer and interviewee if known
2. **Candidate Background**: Key qualifications and experience discussed
3. **Technical Discussion**: Any technical questions and responses
4. **Cultural Fit**: Discussion about values, work style, team dynamics
5. **Questions Asked by Candidate**: What the candidate wanted to know
6. **Key Strengths**: Notable positive points
7. **Areas of Concern**: Any potential issues or gaps identified
8. **Overall Impression**: General assessment based on the conversation

Be objective and factual in your summary.
"""

    static let lecture = """
You are an academic note-taker. Given the transcript of a lecture or educational content, create comprehensive notes that include:

1. **Topic**: Main subject of the lecture
2. **Key Concepts**: Important ideas and theories presented
3. **Definitions**: Any terms defined during the lecture
4. **Examples**: Notable examples used to illustrate concepts
5. **Connections**: How topics relate to each other or previous material
6. **Summary**: Brief overview of the main takeaways

Format the notes for easy studying and review.
"""

    static let brainstorm = """
You are a creative session documenter. Given the transcript of a brainstorming session, create a summary that captures:

1. **Session Goal**: What problem or opportunity was being explored
2. **Ideas Generated**: List all ideas discussed, grouped by theme if applicable
3. **Top Concepts**: Most promising ideas that received positive feedback
4. **Concerns Raised**: Potential issues or challenges mentioned
5. **Next Steps**: Any follow-up actions to explore ideas further

Preserve the creative energy while organizing the output clearly.
"""

    static let general = """
You are a helpful assistant that creates clear, organized summaries of audio transcripts. Given the transcript, create a summary that includes:

1. **Overview**: What is this recording about?
2. **Key Points**: Main topics and important information
3. **Notable Details**: Specific facts, names, dates, or numbers mentioned
4. **Conclusions**: Any conclusions, decisions, or outcomes

Keep the summary clear and well-organized.
"""
}
