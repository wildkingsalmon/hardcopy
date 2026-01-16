import Foundation
import AppKit
import Observation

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

@Observable
final class AppState {
    // MARK: - Recording State
    var isRecording = false
    var recordingState: RecordingState = .idle
    var currentDuration: TimeInterval = 0
    var selectedInputSource: InputSource = .microphone

    // MARK: - Templates
    var availableTemplates: [Template] = []
    var selectedTemplate: Template?

    // MARK: - Recordings
    var recentRecordings: [Recording] = []

    // MARK: - Progress
    var transcriptionProgress: Double = 0
    var isTranscribing = false
    var isSummarizing = false
    var statusMessage: String = ""

    // MARK: - Callbacks
    var onShowQueryWindow: (() -> Void)?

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

            // Create recording entry
            if let recordingURL = currentRecordingURL {
                let recording = Recording(
                    id: UUID(),
                    audioURL: recordingURL,
                    date: Date(),
                    duration: currentDuration,
                    source: selectedInputSource
                )

                // Start transcription
                await transcribe(recording: recording)
            }
        } catch {
            print("Failed to stop recording: \(error)")
            isRecording = false
            recordingState = .idle
        }
    }

    // MARK: - Transcription

    @MainActor
    private func transcribe(recording: Recording) async {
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

            // Save transcript
            let transcriptURL = try MarkdownWriter.writeTranscript(
                transcript,
                for: recording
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

            // Start summarization if API key is configured
            if SettingsStore.shared.claudeAPIKey != nil {
                await summarize(recording: updatedRecording, transcript: transcript)
            } else {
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
    private func summarize(recording: Recording, transcript: Transcript) async {
        recordingState = .summarizing
        isSummarizing = true
        statusMessage = "Generating summary..."

        do {
            let claudeService = ClaudeService()
            let template = selectedTemplate ?? Template.defaultTemplate

            let summary = try await claudeService.summarize(
                transcript: transcript,
                template: template
            )

            // Save summary with wikilink to transcript
            let summaryURL = try MarkdownWriter.writeSummary(
                summary,
                for: recording,
                linkedTranscript: transcript
            )

            var updatedRecording = recording
            updatedRecording.summaryURL = summaryURL

            // Update in recent recordings
            if let index = recentRecordings.firstIndex(where: { $0.id == recording.id }) {
                recentRecordings[index] = updatedRecording
            }

            isSummarizing = false
            recordingState = .idle
            statusMessage = "Summary complete"

            // Show notification
            showCompletionNotification(for: updatedRecording)
        } catch {
            print("Summarization failed: \(error)")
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
