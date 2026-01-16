import SwiftUI

struct WhisperDownloadView: View {
    let onContinue: () -> Void

    @State private var selectedModel: WhisperModel = .base
    @State private var isDownloading = false
    @State private var downloadProgress: Double = 0
    @State private var errorMessage: String?

    private var isModelReady: Bool {
        WhisperTranscriber.isModelDownloaded(selectedModel)
    }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "cpu.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.accent)
            }

            VStack(spacing: 12) {
                Text("AI MODEL")
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .tracking(3)

                Text("Select transcription model")
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 8) {
                ForEach(WhisperModel.allCases, id: \.rawValue) { model in
                    ModelRow(
                        model: model,
                        isSelected: selectedModel == model,
                        isDownloaded: WhisperTranscriber.isModelDownloaded(model)
                    ) {
                        selectedModel = model
                    }
                }
            }
            .disabled(isDownloading)

            if isDownloading {
                VStack(spacing: 8) {
                    ProgressView(value: downloadProgress)
                        .frame(maxWidth: 300)

                    Text("DOWNLOADING...")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }

            if let error = errorMessage {
                Text(error)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.red)
            }

            Text("Models run 100% locally. Larger = more accurate.")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)

            Spacer()

            HStack(spacing: 16) {
                Button(action: onContinue) {
                    Text("SKIP")
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                        .frame(maxWidth: 100)
                }
                .buttonStyle(BorderedButtonStyle())
                .controlSize(.large)

                if isModelReady {
                    Button {
                        SettingsStore.shared.whisperModel = selectedModel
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
                    Button(action: downloadModel) {
                        Text("DOWNLOAD")
                            .font(.system(.body, design: .monospaced))
                            .fontWeight(.semibold)
                            .frame(maxWidth: 140)
                    }
                    .buttonStyle(BorderedProminentButtonStyle())
                    .controlSize(.large)
                    .disabled(isDownloading)
                }
            }

            Spacer()
                .frame(height: 40)
        }
        .padding(48)
        .onAppear {
            for model in WhisperModel.allCases {
                if WhisperTranscriber.isModelDownloaded(model) {
                    selectedModel = model
                    break
                }
            }
        }
    }

    private func downloadModel() {
        isDownloading = true
        downloadProgress = 0
        errorMessage = nil

        Task {
            do {
                try await WhisperTranscriber.downloadModel(selectedModel) { progress in
                    Task { @MainActor in
                        downloadProgress = progress
                    }
                }

                await MainActor.run {
                    isDownloading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isDownloading = false
                }
            }
        }
    }
}

struct ModelRow: View {
    let model: WhisperModel
    let isSelected: Bool
    let isDownloaded: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 16) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .accent : .secondary)
                    .font(.system(size: 18))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(model.displayName.uppercased())
                            .font(.system(.caption, design: .monospaced))
                            .fontWeight(.semibold)
                            .tracking(1)

                        if isDownloaded {
                            Text("READY")
                                .font(.system(size: 9, design: .monospaced))
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.2))
                                .foregroundStyle(.green)
                                .cornerRadius(3)
                        }
                    }

                    Text(model.approximateSize)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Quality bars
                HStack(spacing: 2) {
                    ForEach(0..<4, id: \.self) { index in
                        Rectangle()
                            .fill(index < qualityLevel ? Color.accentColor : Color.white.opacity(0.2))
                            .frame(width: 3, height: 8 + Double(index) * 2)
                    }
                }
            }
            .padding(14)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color("GunmetalLight"))
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isSelected ? Color.accentColor.opacity(0.5) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var qualityLevel: Int {
        switch model {
        case .base: return 1
        case .small: return 2
        case .medium: return 3
        case .large: return 4
        }
    }
}

#Preview {
    WhisperDownloadView(onContinue: {})
        .frame(width: 620, height: 680)
}
