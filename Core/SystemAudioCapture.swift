import ScreenCaptureKit
import AVFoundation
import CoreMedia

enum SystemAudioCaptureError: Error, LocalizedError {
    case screenCapturePermissionDenied
    case noDisplaysAvailable
    case failedToCreateStream
    case failedToStartCapture
    case noActiveCapture

    var errorDescription: String? {
        switch self {
        case .screenCapturePermissionDenied:
            return "Screen recording permission is required to capture system audio"
        case .noDisplaysAvailable:
            return "No displays available for capture"
        case .failedToCreateStream:
            return "Failed to create capture stream"
        case .failedToStartCapture:
            return "Failed to start audio capture"
        case .noActiveCapture:
            return "No active capture to stop"
        }
    }
}

actor SystemAudioCapture: NSObject {
    private var stream: SCStream?
    private var assetWriter: AVAssetWriter?
    private var audioInput: AVAssetWriterInput?
    private var outputURL: URL?
    private var isCapturing = false

    func startCapture(to url: URL) async throws {
        // Check permission
        guard CGPreflightScreenCaptureAccess() else {
            CGRequestScreenCaptureAccess()
            throw SystemAudioCaptureError.screenCapturePermissionDenied
        }

        // Get available content
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        guard let display = content.displays.first else {
            throw SystemAudioCaptureError.noDisplaysAvailable
        }

        // Create filter to capture system audio
        // We need to include at least one display to enable audio capture
        let filter = SCContentFilter(display: display, excludingWindows: [])

        // Configure stream for audio only (minimal video)
        let configuration = SCStreamConfiguration()
        configuration.capturesAudio = true
        configuration.excludesCurrentProcessAudio = true
        configuration.sampleRate = 44100
        configuration.channelCount = 2

        // Minimal video capture (required to enable audio)
        configuration.width = 2
        configuration.height = 2
        configuration.minimumFrameInterval = CMTime(value: 1, timescale: 1) // 1 fps
        configuration.showsCursor = false

        // Setup asset writer for audio
        outputURL = url
        assetWriter = try AVAssetWriter(outputURL: url, fileType: .m4a)

        let audioSettings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 2,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
        audioInput?.expectsMediaDataInRealTime = true

        if let audioInput = audioInput {
            assetWriter?.add(audioInput)
        }

        assetWriter?.startWriting()
        assetWriter?.startSession(atSourceTime: .zero)

        // Create and start stream
        stream = SCStream(filter: filter, configuration: configuration, delegate: nil)

        let streamOutput = StreamOutput(audioInput: audioInput)

        try stream?.addStreamOutput(
            streamOutput,
            type: .audio,
            sampleHandlerQueue: DispatchQueue(label: "com.hardcopy.audiocapture")
        )

        try await stream?.startCapture()
        isCapturing = true
    }

    func stopCapture() async throws {
        guard isCapturing, let stream = stream else {
            throw SystemAudioCaptureError.noActiveCapture
        }

        try await stream.stopCapture()

        audioInput?.markAsFinished()
        await assetWriter?.finishWriting()

        self.stream = nil
        self.assetWriter = nil
        self.audioInput = nil
        self.isCapturing = false
    }

    // MARK: - Permission Helpers

    static var hasPermission: Bool {
        CGPreflightScreenCaptureAccess()
    }

    static func requestPermission() {
        CGRequestScreenCaptureAccess()
    }

    static func openSystemPreferences() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!
        NSWorkspace.shared.open(url)
    }
}

// MARK: - Stream Output Handler

private class StreamOutput: NSObject, SCStreamOutput {
    private let audioInput: AVAssetWriterInput?
    private var hasStartedWriting = false
    private var firstSampleTime: CMTime?

    init(audioInput: AVAssetWriterInput?) {
        self.audioInput = audioInput
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }
        guard let audioInput = audioInput, audioInput.isReadyForMoreMediaData else { return }

        // Adjust timing for the first sample
        if firstSampleTime == nil {
            firstSampleTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        }

        // Offset the sample buffer timing
        if let firstTime = firstSampleTime {
            var timing = CMSampleTimingInfo()
            let originalTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            timing.presentationTimeStamp = CMTimeSubtract(originalTime, firstTime)
            timing.duration = CMSampleBufferGetDuration(sampleBuffer)
            timing.decodeTimeStamp = .invalid

            var adjustedBuffer: CMSampleBuffer?
            CMSampleBufferCreateCopyWithNewTiming(
                allocator: kCFAllocatorDefault,
                sampleBuffer: sampleBuffer,
                sampleTimingEntryCount: 1,
                sampleTimingArray: &timing,
                sampleBufferOut: &adjustedBuffer
            )

            if let buffer = adjustedBuffer {
                audioInput.append(buffer)
            }
        }
    }
}
