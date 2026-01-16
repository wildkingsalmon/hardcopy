import AVFoundation

enum AudioRecorderError: Error, LocalizedError {
    case microphonePermissionDenied
    case failedToCreateRecorder
    case failedToStartRecording
    case noActiveRecording

    var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied:
            return "Microphone permission is required to record audio"
        case .failedToCreateRecorder:
            return "Failed to initialize audio recorder"
        case .failedToStartRecording:
            return "Failed to start recording"
        case .noActiveRecording:
            return "No active recording to stop"
        }
    }
}

@MainActor
final class AudioRecorder {
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?

    func startRecording(to url: URL) async throws {
        // Check permission
        let permissionGranted = await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                continuation.resume(returning: granted)
            }
        }

        guard permissionGranted else {
            throw AudioRecorderError.microphonePermissionDenied
        }

        // Recording settings for AAC encoding
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        // Create recorder
        let recorder = try AVAudioRecorder(url: url, settings: settings)
        recorder.prepareToRecord()

        guard recorder.record() else {
            throw AudioRecorderError.failedToStartRecording
        }

        self.audioRecorder = recorder
        self.recordingURL = url
    }

    func stopRecording() async throws {
        guard let recorder = audioRecorder else {
            throw AudioRecorderError.noActiveRecording
        }

        recorder.stop()
        self.audioRecorder = nil
    }

    func pauseRecording() {
        audioRecorder?.pause()
    }

    func resumeRecording() {
        audioRecorder?.record()
    }

    var isRecording: Bool {
        audioRecorder?.isRecording ?? false
    }

    var currentTime: TimeInterval {
        audioRecorder?.currentTime ?? 0
    }
}
