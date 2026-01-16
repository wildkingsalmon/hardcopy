import Foundation
import AVFoundation
@preconcurrency import WhisperKit

enum TranscriberError: Error, LocalizedError {
    case modelNotDownloaded
    case failedToLoadModel
    case transcriptionFailed(String)
    case audioFileNotFound

    var errorDescription: String? {
        switch self {
        case .modelNotDownloaded:
            return "Whisper model has not been downloaded"
        case .failedToLoadModel:
            return "Failed to load Whisper model"
        case .transcriptionFailed(let message):
            return "Transcription failed: \(message)"
        case .audioFileNotFound:
            return "Audio file not found"
        }
    }
}

actor WhisperTranscriber {
    private var whisperKit: WhisperKit?

    func transcribe(
        audioURL: URL,
        progressHandler: @escaping @Sendable (Double) -> Void
    ) async throws -> Transcript {
        // Verify audio file exists
        guard FileManager.default.fileExists(atPath: audioURL.path) else {
            throw TranscriberError.audioFileNotFound
        }

        // Initialize WhisperKit if needed
        if whisperKit == nil {
            let modelName = SettingsStore.shared.whisperModel.whisperKitModelName

            // WhisperKit handles model download automatically
            whisperKit = try await WhisperKit(model: modelName)
        }

        guard let whisper = whisperKit else {
            throw TranscriberError.failedToLoadModel
        }

        // Configure transcription options
        let options = DecodingOptions(
            task: .transcribe,
            language: "en",
            wordTimestamps: true
        )

        // Perform transcription
        let results = try await whisper.transcribe(
            audioPath: audioURL.path,
            decodeOptions: options
        )

        // Signal completion
        await MainActor.run {
            progressHandler(1.0)
        }

        // Convert results to our Transcript model
        var segments: [TranscriptSegment] = []
        for result in results {
            for segment in result.segments {
                let cleanedText = cleanWhisperTokens(segment.text)
                guard !cleanedText.isEmpty else { continue }
                let transcriptSegment = TranscriptSegment(
                    startTime: Double(segment.start),
                    endTime: Double(segment.end),
                    text: cleanedText
                )
                segments.append(transcriptSegment)
            }
        }

        let fullText = cleanWhisperTokens(
            results
                .map { $0.text }
                .joined(separator: " ")
        )

        // Get audio duration
        let duration = try await getAudioDuration(url: audioURL)

        return Transcript(
            id: UUID(),
            date: Date(),
            duration: duration,
            source: SettingsStore.shared.defaultInputSource,
            text: fullText,
            segments: segments
        )
    }

    private func getAudioDuration(url: URL) async throws -> TimeInterval {
        let asset = AVURLAsset(url: url)
        let duration = try await asset.load(.duration)
        return CMTimeGetSeconds(duration)
    }

    /// Removes WhisperKit special tokens from transcription text
    private func cleanWhisperTokens(_ text: String) -> String {
        var cleaned = text

        // Remove special tokens like <|startoftranscript|>, <|en|>, <|transcribe|>, <|notimestamps|>, <|endoftext|>
        let specialTokens = [
            "<|startoftranscript|>",
            "<|endoftranscript|>",
            "<|transcribe|>",
            "<|translate|>",
            "<|notimestamps|>",
            "<|endoftext|>",
            "<|en|>",
            "<|zh|>",
            "<|de|>",
            "<|es|>",
            "<|ru|>",
            "<|ko|>",
            "<|fr|>",
            "<|ja|>",
            "<|pt|>",
            "<|tr|>",
            "<|pl|>",
            "<|nl|>",
            "<|it|>"
        ]

        for token in specialTokens {
            cleaned = cleaned.replacingOccurrences(of: token, with: "")
        }

        // Remove timestamp tokens like <|0.00|>, <|7.46|>, etc.
        let timestampPattern = #"<\|\d+\.\d+\|>"#
        if let regex = try? NSRegularExpression(pattern: timestampPattern) {
            cleaned = regex.stringByReplacingMatches(
                in: cleaned,
                range: NSRange(cleaned.startIndex..., in: cleaned),
                withTemplate: ""
            )
        }

        // Clean up extra whitespace
        cleaned = cleaned
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return cleaned
    }

    // MARK: - Model Management

    static func downloadModel(
        _ model: WhisperModel,
        progressHandler: @escaping @Sendable (Double) -> Void
    ) async throws {
        // WhisperKit handles model download automatically during initialization
        _ = try await WhisperKit(model: model.whisperKitModelName)
        await MainActor.run {
            progressHandler(1.0)
        }
    }

    static func isModelDownloaded(_ model: WhisperModel) -> Bool {
        // Check if model files exist in WhisperKit's default cache location
        let modelPath = URL.documentsDirectory
            .appendingPathComponent("huggingface")
            .appendingPathComponent("models")
            .appendingPathComponent("argmaxinc")
            .appendingPathComponent("whisperkit-coreml")
            .appendingPathComponent(model.whisperKitModelName)

        return FileManager.default.fileExists(atPath: modelPath.path)
    }

    static func availableModels() async -> [WhisperModel] {
        WhisperModel.allCases
    }

    func unloadModel() {
        whisperKit = nil
    }
}
