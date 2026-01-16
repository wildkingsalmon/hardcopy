import SwiftUI
import AppKit

final class QueryWindowController: NSWindowController {
    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        window.title = "Ask Hardcopy"
        window.center()
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 400, height: 300)

        super.init(window: window)

        let contentView = QueryView(appState: appState)
        window.contentView = NSHostingView(rootView: contentView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

struct QueryView: View {
    let appState: AppState

    @State private var query = ""
    @State private var isSearching = false
    @State private var searchResults: [Recording] = []
    @State private var selectedRecordings: Set<UUID> = []
    @State private var answer = ""
    @State private var isAnswering = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("Ask a question about your recordings...", text: $query)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        search()
                    }

                if isSearching || isAnswering {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.1))

            Divider()

            if !answer.isEmpty {
                // Answer section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.accent)
                        Text("Answer")
                            .font(.headline)
                        Spacer()

                        Button {
                            answer = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView {
                        Text(answer)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
                .background(Color.accentColor.opacity(0.05))

                Divider()
            }

            if let error = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.caption)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.orange.opacity(0.1))
            }

            // Results list
            if searchResults.isEmpty && !query.isEmpty && !isSearching {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No matching transcripts found")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if !searchResults.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Relevant Transcripts")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Spacer()

                        if !selectedRecordings.isEmpty {
                            Button("Ask Claude") {
                                askClaude()
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .disabled(isAnswering)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    List(searchResults, selection: $selectedRecordings) { recording in
                        SearchResultRow(recording: recording)
                            .tag(recording.id)
                    }
                    .listStyle(.plain)
                }
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "text.magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)

                    Text("Search your transcripts")
                        .font(.headline)
                        .foregroundStyle(.secondary)

                    Text("Type a question to find relevant recordings and get AI-powered answers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 300)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }

    private func search() {
        guard !query.isEmpty else { return }

        isSearching = true
        searchResults = []
        errorMessage = nil

        Task {
            let results = await searchTranscripts(query: query)

            await MainActor.run {
                searchResults = results
                isSearching = false

                // Auto-select first few results
                selectedRecordings = Set(results.prefix(3).map(\.id))
            }
        }
    }

    private func searchTranscripts(query: String) async -> [Recording] {
        let notesDir = FileManager.default.hardcopyNotesDirectory
        let queryLower = query.lowercased()

        guard let folders = try? FileManager.default.contentsOfDirectory(
            at: notesDir,
            includingPropertiesForKeys: [.isDirectoryKey]
        ) else {
            return []
        }

        var scoredResults: [(recording: Recording, score: Int)] = []

        for folder in folders {
            guard (try? folder.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
                continue
            }

            let title = folder.lastPathComponent
            let transcriptFilename = "\(title) - Transcript.md"
            let transcriptURL = folder.appendingPathComponent(transcriptFilename)

            guard let content = try? String(contentsOf: transcriptURL, encoding: .utf8) else {
                continue
            }

            let contentLower = content.lowercased()
            var score = 0

            // Score based on content matches
            let words = queryLower.split(separator: " ")
            for word in words {
                if contentLower.contains(word) {
                    score += 10
                }
            }

            // Bonus for exact phrase match
            if contentLower.contains(queryLower) {
                score += 50
            }

            // Bonus for title match
            if title.lowercased().contains(queryLower) {
                score += 30
            }

            if score > 0 {
                let recording = Recording(
                    id: UUID(),
                    audioURL: FileManager.default.hardcopyRecordingsDirectory.appendingPathComponent("temp.m4a"),
                    date: Date(),
                    duration: 0,
                    source: .microphone,
                    title: title,
                    transcriptURL: transcriptURL
                )

                scoredResults.append((recording, score))
            }
        }

        // Sort by score and return top results
        return scoredResults
            .sorted { $0.score > $1.score }
            .prefix(10)
            .map(\.recording)
    }

    private func askClaude() {
        guard !selectedRecordings.isEmpty else { return }
        guard SettingsStore.shared.claudeAPIKey != nil else {
            errorMessage = "Claude API key not configured. Add it in Settings."
            return
        }

        isAnswering = true
        errorMessage = nil

        Task {
            // Load transcripts for selected recordings
            let selectedRecordingsList = searchResults.filter { selectedRecordings.contains($0.id) }
            var transcripts: [Transcript] = []

            for recording in selectedRecordingsList {
                if let url = recording.transcriptURL,
                   let content = try? String(contentsOf: url, encoding: .utf8) {
                    // Parse the transcript content (simplified)
                    let transcript = Transcript(
                        id: UUID(),
                        date: recording.date,
                        duration: recording.duration,
                        source: recording.source,
                        text: content,
                        segments: []
                    )
                    transcripts.append(transcript)
                }
            }

            do {
                let claudeService = ClaudeService()
                let response = try await claudeService.query(question: query, context: transcripts)

                await MainActor.run {
                    answer = response
                    isAnswering = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isAnswering = false
                }
            }
        }
    }
}

struct SearchResultRow: View {
    let recording: Recording

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(recording.displayName)
                    .font(.headline)

                Text(recording.formattedDate)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if recording.hasTranscript {
                Image(systemName: "doc.text.fill")
                    .foregroundStyle(.accent)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    QueryView(appState: AppState())
        .frame(width: 600, height: 500)
}
