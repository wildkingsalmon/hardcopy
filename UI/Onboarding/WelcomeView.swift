import SwiftUI

struct WelcomeView: View {
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            // Logo/Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "lock.doc.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.accent)
            }

            VStack(spacing: 12) {
                Text("HARDCOPY")
                    .font(.system(size: 32, weight: .bold, design: .monospaced))
                    .tracking(4)

                Text("Secure local transcription")
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                FeatureRow(
                    icon: "shield.lefthalf.filled",
                    title: "LOCAL PROCESSING",
                    description: "Audio never leaves your device"
                )

                FeatureRow(
                    icon: "eye.slash.fill",
                    title: "ZERO CLOUD",
                    description: "No accounts, no telemetry, no tracking"
                )

                FeatureRow(
                    icon: "cpu.fill",
                    title: "ON-DEVICE AI",
                    description: "Whisper runs entirely on your Mac"
                )

                FeatureRow(
                    icon: "doc.text.fill",
                    title: "YOUR DATA",
                    description: "Plain markdown files you control"
                )
            }
            .padding(24)
            .background(Color("GunmetalLight"))
            .cornerRadius(8)

            Spacer()

            Button(action: onContinue) {
                Text("CONTINUE")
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
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .frame(width: 24)
                .foregroundStyle(.accent)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.semibold)
                    .tracking(1)
                Text(description)
                    .font(.system(.caption, design: .default))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    WelcomeView(onContinue: {})
        .frame(width: 620, height: 680)
}
