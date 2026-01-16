import AppKit
import AVFoundation
import ScreenCaptureKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    private var hotkeyManager: HotkeyManager?
    private var onboardingWindowController: OnboardingWindowController?
    private var queryWindowController: QueryWindowController?
    private var postRecordingWindowController: PostRecordingWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Setup directories
        FileManager.default.setupHardcopyDirectories()

        // Copy default templates if needed
        FileManager.default.copyDefaultTemplatesIfNeeded()

        // Load templates
        appState.loadTemplates()

        // Load recent recordings
        appState.loadRecentRecordings()

        // Setup and start hotkey manager (no permissions needed for Cmd+Shift+H)
        setupHotkeyManager()

        // Listen for onboarding complete
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleOnboardingComplete),
            name: NSNotification.Name("OnboardingComplete"),
            object: nil
        )

        // Check if onboarding is needed
        if !SettingsStore.shared.hasCompletedOnboarding {
            showOnboarding()
        } else {
            // Request permissions if not granted
            requestPermissionsIfNeeded()
        }

        // Register for state changes
        appState.onShowQueryWindow = { [weak self] in
            self?.showQueryWindow()
        }

        appState.onShowPostRecordingWindow = { [weak self] recordingURL in
            self?.showPostRecordingWindow(recordingURL: recordingURL)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotkeyManager?.stop()
    }

    private func setupHotkeyManager() {
        hotkeyManager = HotkeyManager()
        hotkeyManager?.onHotkeyPressed = { [weak self] in
            guard let self = self else { return }
            Task { @MainActor in
                if self.appState.isRecording {
                    await self.appState.stopRecording()
                } else {
                    await self.appState.startRecording()
                }
            }
        }

        // Start immediately - no special permissions needed for Cmd+Shift+H
        hotkeyManager?.start()
    }

    private func requestPermissionsIfNeeded() {
        // Request microphone permission
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            if !granted {
                print("Microphone permission denied")
            }
        }
    }

    func showOnboarding() {
        if onboardingWindowController == nil {
            onboardingWindowController = OnboardingWindowController(appState: appState)
        }
        onboardingWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showQueryWindow() {
        if queryWindowController == nil {
            queryWindowController = QueryWindowController(appState: appState)
        }
        queryWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showPostRecordingWindow(recordingURL: URL) {
        postRecordingWindowController = PostRecordingWindowController(
            appState: appState,
            recordingURL: recordingURL,
            onComplete: { [weak self] title, template in
                guard let self = self else { return }
                Task { @MainActor in
                    await self.appState.processRecording(
                        url: recordingURL,
                        title: title,
                        template: template
                    )
                }
            }
        )
        postRecordingWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func handleOnboardingComplete() {
        onOnboardingComplete()
    }

    func onOnboardingComplete() {
        SettingsStore.shared.hasCompletedOnboarding = true
        onboardingWindowController?.close()
        onboardingWindowController = nil
    }
}
