import SwiftUI

struct SettingsWindow: View {
    @EnvironmentObject private var appState: AppState

    @State private var selectedInputSource: InputSource = SettingsStore.shared.defaultInputSource
    @State private var selectedModel: WhisperModel = SettingsStore.shared.whisperModel
    @State private var selectedTemplateID: String? = SettingsStore.shared.defaultTemplateID
    @State private var storagePath: String = SettingsStore.shared.storageLocation ?? ""
    @State private var useDefaultLocation: Bool = SettingsStore.shared.storageLocation == nil
    @State private var audioFeedback: Bool = SettingsStore.shared.audioFeedbackEnabled
    @State private var launchAtLogin: Bool = SettingsStore.shared.launchAtLogin

    @State private var apiKey: String = ""
    @State private var showAPIKey = false
    @State private var isValidatingKey = false
    @State private var keyValidationStatus: KeyValidationStatus = .none

    enum KeyValidationStatus {
        case none, valid, invalid
    }

    var body: some View {
        TabView {
            GeneralSettingsView(
                selectedInputSource: $selectedInputSource,
                selectedTemplateID: $selectedTemplateID,
                audioFeedback: $audioFeedback,
                launchAtLogin: $launchAtLogin,
                templates: appState.availableTemplates
            )
            .tabItem {
                Label("General", systemImage: "gear")
            }

            TranscriptionSettingsView(
                selectedModel: $selectedModel
            )
            .tabItem {
                Label("Transcription", systemImage: "waveform")
            }

            APISettingsView(
                apiKey: $apiKey,
                showAPIKey: $showAPIKey,
                isValidating: $isValidatingKey,
                validationStatus: $keyValidationStatus
            )
            .tabItem {
                Label("API", systemImage: "key")
            }

            StorageSettingsView(
                storagePath: $storagePath,
                useDefaultLocation: $useDefaultLocation
            )
            .tabItem {
                Label("Storage", systemImage: "folder")
            }

            AboutView()
            .tabItem {
                Label("About", systemImage: "info.circle")
            }
        }
        .frame(width: 500, height: 400)
        .onAppear {
            loadSettings()
        }
        .onChange(of: selectedInputSource) { _, newValue in
            SettingsStore.shared.defaultInputSource = newValue
        }
        .onChange(of: selectedModel) { _, newValue in
            SettingsStore.shared.whisperModel = newValue
        }
        .onChange(of: selectedTemplateID) { _, newValue in
            SettingsStore.shared.defaultTemplateID = newValue
        }
        .onChange(of: audioFeedback) { _, newValue in
            SettingsStore.shared.audioFeedbackEnabled = newValue
        }
        .onChange(of: launchAtLogin) { _, newValue in
            SettingsStore.shared.launchAtLogin = newValue
        }
    }

    private func loadSettings() {
        if let key = SettingsStore.shared.claudeAPIKey {
            apiKey = key
            keyValidationStatus = .valid
        }
    }
}

// MARK: - General Settings

struct GeneralSettingsView: View {
    @Binding var selectedInputSource: InputSource
    @Binding var selectedTemplateID: String?
    @Binding var audioFeedback: Bool
    @Binding var launchAtLogin: Bool
    let templates: [Template]

    var body: some View {
        Form {
            Section {
                Picker("Default Input", selection: $selectedInputSource) {
                    Text("Microphone").tag(InputSource.microphone)
                    Text("System Audio").tag(InputSource.systemAudio)
                }

                Picker("Default Template", selection: $selectedTemplateID) {
                    Text("None").tag(nil as String?)
                    ForEach(templates) { template in
                        Text(template.name).tag(template.id as String?)
                    }
                }
            }

            Section {
                Toggle("Audio feedback on start/stop", isOn: $audioFeedback)
                Toggle("Launch at login", isOn: $launchAtLogin)
            }

            Section {
                HStack {
                    Text("Hotkey")
                    Spacer()
                    Text("⌘⇧H")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Transcription Settings

struct TranscriptionSettingsView: View {
    @Binding var selectedModel: WhisperModel

    var body: some View {
        Form {
            Section("Whisper Model") {
                ForEach(WhisperModel.allCases, id: \.rawValue) { model in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(model.displayName)
                            Text(model.approximateSize)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if WhisperTranscriber.isModelDownloaded(model) {
                            if selectedModel == model {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.accent)
                            } else {
                                Button("Select") {
                                    selectedModel = model
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        } else {
                            Button("Download") {
                                downloadModel(model)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private func downloadModel(_ model: WhisperModel) {
        Task {
            try? await WhisperTranscriber.downloadModel(model) { _ in }
        }
    }
}

// MARK: - API Settings

struct APISettingsView: View {
    @Binding var apiKey: String
    @Binding var showAPIKey: Bool
    @Binding var isValidating: Bool
    @Binding var validationStatus: SettingsWindow.KeyValidationStatus

    var body: some View {
        Form {
            Section("Claude API Key") {
                HStack {
                    if showAPIKey {
                        TextField("sk-ant-...", text: $apiKey)
                    } else {
                        SecureField("sk-ant-...", text: $apiKey)
                    }

                    Button {
                        showAPIKey.toggle()
                    } label: {
                        Image(systemName: showAPIKey ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.borderless)
                }

                HStack {
                    if validationStatus == .valid {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("Valid")
                            .foregroundStyle(.green)
                    } else if validationStatus == .invalid {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.red)
                        Text("Invalid")
                            .foregroundStyle(.red)
                    }

                    Spacer()

                    Button("Validate & Save") {
                        validateAndSave()
                    }
                    .disabled(apiKey.isEmpty || isValidating)
                }
            }

            Section {
                Link("Get API Key from Anthropic",
                     destination: URL(string: "https://console.anthropic.com/settings/keys")!)
            }
        }
        .formStyle(.grouped)
        .padding()
    }

    private func validateAndSave() {
        isValidating = true

        Task {
            let isValid = await SettingsStore.shared.validateAPIKey(apiKey)

            await MainActor.run {
                isValidating = false
                if isValid {
                    SettingsStore.shared.claudeAPIKey = apiKey
                    validationStatus = .valid
                } else {
                    validationStatus = .invalid
                }
            }
        }
    }
}

// MARK: - Storage Settings

struct StorageSettingsView: View {
    @Binding var storagePath: String
    @Binding var useDefaultLocation: Bool

    var body: some View {
        Form {
            Section("Storage Location") {
                Toggle("Use default location (~/Hardcopy)", isOn: $useDefaultLocation)

                if !useDefaultLocation {
                    HStack {
                        TextField("Path", text: $storagePath)
                        Button("Browse...") {
                            selectFolder()
                        }
                    }
                } else {
                    Text("~/Hardcopy")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                Button("Open Hardcopy Folder") {
                    NSWorkspace.shared.open(FileManager.default.hardcopyDirectory)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
        .onChange(of: useDefaultLocation) { _, newValue in
            if newValue {
                SettingsStore.shared.storageLocation = nil
                storagePath = ""
            }
        }
        .onChange(of: storagePath) { _, newValue in
            if !useDefaultLocation && !newValue.isEmpty {
                SettingsStore.shared.storageLocation = newValue
            }
        }
    }

    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            storagePath = url.path
        }
    }
}

// MARK: - About View

struct AboutView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.accent)

            Text("Hardcopy")
                .font(.title)
                .fontWeight(.bold)

            Text("Version 1.0")
                .foregroundStyle(.secondary)

            Text("Local audio recording, transcription, and summarization")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Spacer()

            VStack(spacing: 8) {
                Link("WhisperKit by Argmax",
                     destination: URL(string: "https://github.com/argmaxinc/WhisperKit")!)
                Link("Powered by Claude",
                     destination: URL(string: "https://www.anthropic.com")!)
            }
            .font(.caption)
        }
        .padding(40)
    }
}

#Preview {
    SettingsWindow()
        .environmentObject(AppState())
}
