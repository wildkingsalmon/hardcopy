import SwiftUI
import AppKit

struct TutorialView: View {
    let appState: AppState
    let onComplete: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "keyboard.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.accent)
            }

            VStack(spacing: 12) {
                Text("HOTKEY")
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .tracking(3)

                Text("Toggle recording from anywhere")
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            // Hotkey display
            VStack(spacing: 16) {
                HStack(spacing: 4) {
                    KeyCap(text: "⌘")
                    KeyCap(text: "⇧")
                    KeyCap(text: "␣")
                }

                Text("Press Cmd+Shift+Space to start/stop recording")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            // Live status area
            VStack(spacing: 16) {
                if appState.isRecording {
                    VStack(spacing: 12) {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 12, height: 12)
                            Text("RECORDING")
                                .font(.system(.caption, design: .monospaced))
                                .fontWeight(.bold)
                                .foregroundStyle(.red)
                        }

                        Text(appState.formattedDuration)
                            .font(.system(size: 36, weight: .medium, design: .monospaced))

                        Text("Press ⌘⇧␣ to stop")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                } else {
                    VStack(spacing: 8) {
                        Text("TRY IT NOW")
                            .font(.system(.caption2, design: .monospaced))
                            .fontWeight(.semibold)
                            .tracking(1)
                            .foregroundStyle(.secondary)

                        Text("Press ⌘⇧␣ to test")
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 24)
                }
            }
            .frame(height: 120)
            .frame(maxWidth: 300)
            .padding(20)
            .background(Color("GunmetalLight"))
            .cornerRadius(12)

            Spacer()

            Button {
                finishOnboarding()
            } label: {
                Text("FINISH SETUP")
                    .font(.system(.body, design: .monospaced))
                    .fontWeight(.semibold)
                    .frame(maxWidth: 200)
            }
            .buttonStyle(BorderedProminentButtonStyle())
            .controlSize(.large)

            Spacer()
                .frame(height: 40)
        }
        .padding(48)
    }

    private func finishOnboarding() {
        NotificationCenter.default.post(name: NSNotification.Name("OnboardingComplete"), object: nil)
    }
}

struct KeyCap: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(.title3, design: .monospaced))
            .fontWeight(.medium)
            .frame(minWidth: 40, minHeight: 40)
            .background(Color("GunmetalLight"))
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.accentColor.opacity(0.5), lineWidth: 1)
            )
    }
}

#Preview {
    TutorialView(appState: AppState(), onComplete: {})
        .frame(width: 620, height: 680)
}
