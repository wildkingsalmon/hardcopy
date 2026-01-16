import SwiftUI
import AVFoundation
import ScreenCaptureKit

struct PermissionsView: View {
    let onContinue: () -> Void

    @State private var micPermission: PermissionStatus = .unknown
    @State private var screenPermission: PermissionStatus = .unknown
    @State private var checkTimer: Timer?

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.accent)
            }

            VStack(spacing: 12) {
                Text("PERMISSIONS")
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .tracking(3)

                Text("Required for secure operation")
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 12) {
                PermissionRow(
                    icon: "mic.fill",
                    title: "MICROPHONE",
                    description: "Capture audio input",
                    status: micPermission,
                    onRequest: requestMicPermission
                )

                PermissionRow(
                    icon: "rectangle.dashed.badge.record",
                    title: "SCREEN RECORDING",
                    description: "Capture system audio (optional)",
                    status: screenPermission,
                    onRequest: requestScreenPermission
                )
            }
            .frame(maxWidth: 400)

            Text("All processing happens locally. No data transmitted.")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.top, 8)

            Spacer()

            Button(action: onContinue) {
                Text("CONTINUE")
                    .font(.system(.body, design: .monospaced))
                    .fontWeight(.semibold)
                    .frame(maxWidth: 200)
            }
            .buttonStyle(BorderedProminentButtonStyle())
            .controlSize(.large)
            .disabled(!canContinue)

            if !canContinue {
                Text("Microphone access required")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Spacer()
                .frame(height: 40)
        }
        .padding(48)
        .onAppear {
            checkPermissions()
            // Poll for permission changes
            checkTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
                checkPermissions()
            }
        }
        .onDisappear {
            checkTimer?.invalidate()
            checkTimer = nil
        }
    }

    private var canContinue: Bool {
        micPermission == .granted
    }

    private func checkPermissions() {
        // Check microphone
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            micPermission = .granted
        case .denied, .restricted:
            micPermission = .denied
        case .notDetermined:
            micPermission = .unknown
        @unknown default:
            micPermission = .unknown
        }

        // Check screen recording
        if CGPreflightScreenCaptureAccess() {
            screenPermission = .granted
        } else {
            screenPermission = .unknown
        }
    }

    private func requestMicPermission() {
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                micPermission = granted ? .granted : .denied
            }
        }
    }

    private func requestScreenPermission() {
        CGRequestScreenCaptureAccess()
    }
}

enum PermissionStatus {
    case unknown
    case granted
    case denied
}

struct PermissionRow: View {
    let icon: String
    let title: String
    let description: String
    let status: PermissionStatus
    let onRequest: () -> Void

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
                    .font(.system(.caption2, design: .default))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            statusView
        }
        .padding(16)
        .background(Color("GunmetalLight"))
        .cornerRadius(8)
    }

    @ViewBuilder
    private var statusView: some View {
        switch status {
        case .unknown:
            Button("GRANT") {
                onRequest()
            }
            .font(.system(.caption, design: .monospaced))
            .buttonStyle(BorderedButtonStyle())
            .controlSize(.small)

        case .granted:
            HStack(spacing: 4) {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                Text("OK")
                    .font(.system(.caption, design: .monospaced))
            }
            .foregroundStyle(.green)

        case .denied:
            Button("SETTINGS") {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy")!)
            }
            .font(.system(.caption, design: .monospaced))
            .buttonStyle(BorderedButtonStyle())
            .controlSize(.small)
        }
    }
}

#Preview {
    PermissionsView(onContinue: {})
        .frame(width: 620, height: 680)
}
