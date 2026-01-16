import SwiftUI
import AppKit

final class OnboardingWindowController: NSWindowController {
    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 680),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )

        window.title = "HARDCOPY SETUP"
        window.center()
        window.isReleasedWhenClosed = false

        super.init(window: window)

        let contentView = OnboardingContainerView(
            appState: appState,
            onComplete: { [weak self] in
                self?.onComplete()
            }
        )

        window.contentView = NSHostingView(rootView: contentView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func onComplete() {
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.onOnboardingComplete()
        }
    }
}

struct OnboardingContainerView: View {
    let appState: AppState
    let onComplete: () -> Void

    @State private var currentStep = 0

    private let totalSteps = 6

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            HStack(spacing: 8) {
                ForEach(0..<totalSteps, id: \.self) { index in
                    Circle()
                        .fill(index <= currentStep ? Color.accentColor : Color.white.opacity(0.2))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, 20)

            // Content
            Group {
                switch currentStep {
                case 0:
                    WelcomeView(onContinue: nextStep)
                case 1:
                    PermissionsView(onContinue: nextStep)
                case 2:
                    WhisperDownloadView(onContinue: nextStep)
                case 3:
                    APIKeyView(onContinue: nextStep, onSkip: nextStep)
                case 4:
                    StorageLocationView(onContinue: nextStep)
                case 5:
                    TutorialView(appState: appState, onComplete: onComplete)
                default:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 620, height: 680)
        .background(Color("Gunmetal"))
        .preferredColorScheme(.dark)
    }

    private func nextStep() {
        withAnimation {
            currentStep += 1
        }
    }
}
