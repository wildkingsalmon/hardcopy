import Foundation
import AppKit
import Combine

// Debug logging to file
private func debugLog(_ message: String) {
    let logFile = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Hardcopy/debug.log")
    let timestamp = ISO8601DateFormatter().string(from: Date())
    let line = "[\(timestamp)] \(message)\n"
    if let data = line.data(using: .utf8) {
        if FileManager.default.fileExists(atPath: logFile.path) {
            if let handle = try? FileHandle(forWritingTo: logFile) {
                handle.seekToEndOfFile()
                handle.write(data)
                handle.closeFile()
            }
        } else {
            try? data.write(to: logFile)
        }
    }
}

enum InputSource: String, Codable {
    case microphone
    case systemAudio
}

enum RecordingState {
    case idle
    case recording
    case transcribing
    case summarizing
}

final class AppState: ObservableObject {
    // MARK: - Recording State
    @Published var isRecording = false
    @Published var recordingState: RecordingState = .idle
    @Published var currentDuration: TimeInterval = 0
    @Published var selectedInputSource: InputSource = .microphone

    // MARK: - Templates
    @Published var availableTemplates: [Template] = []
    @Published var selectedTemplate: Template?

    // MARK: - Recordings
    @Published var recentRecordings: [Recording] = []

    // MARK: - Progress
    @Published var transcriptionProgress: Double = 0
    @Published var isTranscribing = false
    @Published var isSummarizing = false
    @Published var statusMessage: String = ""

    // MARK: - Callbacks
    var onShowQueryWindow: (() -> Void)?
    var onShowPostRecordingWindow: ((URL) -> Void)?

    // MARK: - Private
    private var audioRecorder: AudioRecorder?
    private var systemAudioCapture: SystemAudioCapture?
    private var recordingTimer: Timer?
    private var currentRecordingURL: URL?

    // MARK: - Computed Properties

    var formattedDuration: String {
        let minutes = Int(currentDuration) / 60
        let seconds = Int(currentDuration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // MARK: - Recording Control

    @MainActor
    func startRecording() async {
        guard !isRecording else { return }

        let timestamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
            .replacingOccurrences(of: "T", with: "_")
            .prefix(19)

        let filename = "\(timestamp).m4a"
        let recordingURL = FileManager.default.hardcopyRecordingsDirectory
            .appendingPathComponent(String(filename))

        currentRecordingURL = recordingURL

        do {
            switch selectedInputSource {
            case .microphone:
                audioRecorder = AudioRecorder()
                try await audioRecorder?.startRecording(to: recordingURL)

            case .systemAudio:
                systemAudioCapture = SystemAudioCapture()
                try await systemAudioCapture?.startCapture(to: recordingURL)
            }

            isRecording = true
            recordingState = .recording
            currentDuration = 0

            // Notify menu bar icon
            NotificationCenter.default.post(
                name: .recordingStateChanged,
                object: nil,
                userInfo: ["isRecording": true]
            )

            // Play start sound
            if SettingsStore.shared.audioFeedbackEnabled {
                playStartSound()
            }

            // Start duration timer
            recordingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.currentDuration += 1
                }
            }
        } catch {
            print("Failed to start recording: \(error)")
            statusMessage = "Failed to start recording"
        }
    }

    @MainActor
    func stopRecording() async {
        guard isRecording else { return }

        recordingTimer?.invalidate()
        recordingTimer = nil

        // Play stop sound
        if SettingsStore.shared.audioFeedbackEnabled {
            playStopSound()
        }

        do {
            switch selectedInputSource {
            case .microphone:
                try await audioRecorder?.stopRecording()
                audioRecorder = nil

            case .systemAudio:
                try await systemAudioCapture?.stopCapture()
                systemAudioCapture = nil
            }

            isRecording = false

            // Notify menu bar icon
            NotificationCenter.default.post(
                name: .recordingStateChanged,
                object: nil,
                userInfo: ["isRecording": false]
            )

            // Show post-recording window
            if let recordingURL = currentRecordingURL {
                onShowPostRecordingWindow?(recordingURL)
            }
        } catch {
            print("Failed to stop recording: \(error)")
            isRecording = false
            NotificationCenter.default.post(
                name: .recordingStateChanged,
                object: nil,
                userInfo: ["isRecording": false]
            )
            recordingState = .idle
        }
    }

    // MARK: - Process Recording (called from post-recording window)

    @MainActor
    func processRecording(url: URL, title: String, template: Template?) async {
        let recording = Recording(
            id: UUID(),
            audioURL: url,
            date: Date(),
            duration: currentDuration,
            source: selectedInputSource,
            title: title
        )

        await transcribe(recording: recording, customTitle: title, summaryTemplate: template)
    }

    // MARK: - Transcription

    @MainActor
    private func transcribe(recording: Recording, customTitle: String? = nil, summaryTemplate: Template? = nil) async {
        recordingState = .transcribing
        isTranscribing = true
        statusMessage = "Transcribing..."

        do {
            let transcriber = WhisperTranscriber()

            let transcript = try await transcriber.transcribe(
                audioURL: recording.audioURL,
                progressHandler: { [weak self] progress in
                    Task { @MainActor in
                        self?.transcriptionProgress = progress
                    }
                }
            )

            // Save transcript with custom title if provided
            let transcriptURL = try MarkdownWriter.writeTranscript(
                transcript,
                for: recording,
                customTitle: customTitle
            )

            // Update recording with transcript URL
            var updatedRecording = recording
            updatedRecording.transcriptURL = transcriptURL

            // Add to recent recordings
            recentRecordings.insert(updatedRecording, at: 0)
            if recentRecordings.count > 20 {
                recentRecordings = Array(recentRecordings.prefix(20))
            }

            isTranscribing = false

            // Start summarization if template is selected and API key is configured
            if let template = summaryTemplate {
                if SettingsStore.shared.claudeAPIKey != nil {
                    debugLog("Starting summarization with template: \(template.name)")
                    await summarize(recording: updatedRecording, transcript: transcript, template: template)
                } else {
                    debugLog("Skipping summary: No API key configured")
                    recordingState = .idle
                    statusMessage = "Transcription complete (no API key for summary)"
                }
            } else {
                debugLog("Skipping summary: No template selected")
                recordingState = .idle
                statusMessage = "Transcription complete"
            }
        } catch {
            print("Transcription failed: \(error)")
            isTranscribing = false
            recordingState = .idle
            statusMessage = "Transcription failed"
        }
    }

    // MARK: - Summarization

    @MainActor
    private func summarize(recording: Recording, transcript: Transcript, template: Template) async {
        recordingState = .summarizing
        isSummarizing = true
        statusMessage = "Generating summary..."

        do {
            let claudeService = ClaudeService()

            let summary = try await claudeService.summarize(
                transcript: transcript,
                template: template
            )

            // Save summary with wikilink to transcript
            let summaryURL = try MarkdownWriter.writeSummary(
                summary,
                for: recording,
                linkedTranscript: transcript,
                customTitle: recording.title
            )

            var updatedRecording = recording
            updatedRecording.summaryURL = summaryURL

            // Update in recent recordings
            if let index = recentRecordings.firstIndex(where: { $0.id == recording.id }) {
                recentRecordings[index] = updatedRecording
            }

            debugLog("Summary written to: \(summaryURL.path)")
            isSummarizing = false
            recordingState = .idle
            statusMessage = "Summary complete"

            // Show notification
            showCompletionNotification(for: updatedRecording)
        } catch {
            debugLog("Summarization failed: \(error)")
            debugLog("Error details: \(String(describing: error))")
            isSummarizing = false
            recordingState = .idle
            statusMessage = "Summarization failed"
        }
    }

    // MARK: - Templates

    func loadTemplates() {
        availableTemplates = FileManager.default.loadTemplates()
        if selectedTemplate == nil {
            selectedTemplate = availableTemplates.first
        }
    }

    // MARK: - Recordings

    func loadRecentRecordings() {
        recentRecordings = FileManager.default.loadRecentRecordings()
    }

    func openRecording(_ recording: Recording) {
        if let transcriptURL = recording.transcriptURL {
            NSWorkspace.shared.open(transcriptURL)
        } else {
            NSWorkspace.shared.open(recording.audioURL)
        }
    }

    func openHardcopyFolder() {
        NSWorkspace.shared.open(FileManager.default.hardcopyDirectory)
    }

    func showQueryWindow() {
        onShowQueryWindow?()
    }

    // MARK: - Audio Feedback

    private func playStartSound() {
        NSSound(named: "Blow")?.play()
    }

    private func playStopSound() {
        NSSound(named: "Pop")?.play()
    }

    // MARK: - Notifications

    private func showCompletionNotification(for recording: Recording) {
        let notification = NSUserNotification()
        notification.title = "Recording Complete"
        notification.informativeText = "Transcript and summary are ready"
        notification.soundName = NSUserNotificationDefaultSoundName
        NSUserNotificationCenter.default.deliver(notification)
    }
}
