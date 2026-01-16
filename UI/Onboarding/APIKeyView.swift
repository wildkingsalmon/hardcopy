import SwiftUI

struct APIKeyView: View {
    let onContinue: () -> Void
    let onSkip: () -> Void

    @State private var apiKey = ""
    @State private var isValidating = false
    @State private var isValid = false
    @State private var errorMessage: String?
    @State private var showKey = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "key.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.accent)
            }

            VStack(spacing: 12) {
                Text("API KEY")
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .tracking(3)

                Text("Optional: Enable AI summaries")
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                Text("CLAUDE API KEY")
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.semibold)
                    .tracking(1)
                    .foregroundStyle(.secondary)

                HStack {
                    Group {
                        if showKey {
                            TextField("sk-ant-...", text: $apiKey)
                        } else {
                            SecureField("sk-ant-...", text: $apiKey)
                        }
                    }
                    .textFieldStyle(.plain)
                    .font(.system(.body, design: .monospaced))
                    .padding(12)
                    .background(Color("GunmetalLight"))
                    .cornerRadius(6)

                    Button {
                        showKey.toggle()
                    } label: {
                        Image(systemName: showKey ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }

                if let error = errorMessage {
                    Text(error)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.red)
                }

                if isValid {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                        Text("KEY VALIDATED")
                            .font(.system(.caption, design: .monospaced))
                    }
                    .foregroundStyle(.green)
                }

                Button {
                    NSWorkspace.shared.open(URL(string: "https://console.anthropic.com/settings/keys")!)
                } label: {
                    Text("Get API key from Anthropic")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.accent)
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: 400)

            Text("Key stored locally in Keychain. Never transmitted except to Anthropic.")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            HStack(spacing: 16) {
                Button(action: onSkip) {
                    Text("SKIP")
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                        .frame(maxWidth: 100)
                }
                .buttonStyle(BorderedButtonStyle())
                .controlSize(.large)

                if isValid {
                    Button {
                        SettingsStore.shared.claudeAPIKey = apiKey
                        onContinue()
                    } label: {
                        Text("CONTINUE")
                            .font(.system(.body, design: .monospaced))
                            .fontWeight(.semibold)
                            .frame(maxWidth: 140)
                    }
                    .buttonStyle(BorderedProminentButtonStyle())
                    .controlSize(.large)
                } else {
                    Button(action: validateKey) {
                        Text("VALIDATE")
                            .font(.system(.body, design: .monospaced))
                            .fontWeight(.semibold)
                            .frame(maxWidth: 140)
                    }
                    .buttonStyle(BorderedProminentButtonStyle())
                    .controlSize(.large)
                    .disabled(apiKey.isEmpty || isValidating)
                }
            }

            Spacer()
                .frame(height: 40)
        }
        .padding(48)
    }

    private func validateKey() {
        isValidating = true
        errorMessage = nil

        Task {
            let isKeyValid = await SettingsStore.shared.validateAPIKey(apiKey)

            await MainActor.run {
                isValidating = false
                if isKeyValid {
                    isValid = true
                } else {
                    errorMessage = "Invalid key"
                }
            }
        }
    }
}

#Preview {
    APIKeyView(onContinue: {}, onSkip: {})
        .frame(width: 620, height: 680)
}
