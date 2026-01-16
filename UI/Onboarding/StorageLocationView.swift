import SwiftUI

struct StorageLocationView: View {
    let onContinue: () -> Void

    @State private var storagePath: String = ""
    @State private var useDefaultLocation = true

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.accentColor.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "folder.fill")
                    .font(.system(size: 36, weight: .medium))
                    .foregroundStyle(.accent)
            }

            VStack(spacing: 12) {
                Text("STORAGE")
                    .font(.system(size: 28, weight: .bold, design: .monospaced))
                    .tracking(3)

                Text("Where to save your files")
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 16) {
                Toggle(isOn: $useDefaultLocation) {
                    Text("USE DEFAULT LOCATION")
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.semibold)
                        .tracking(1)
                }
                .toggleStyle(.checkbox)

                if useDefaultLocation {
                    HStack {
                        Image(systemName: "folder")
                            .foregroundStyle(.secondary)
                        Text("~/Hardcopy")
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color("GunmetalLight"))
                    .cornerRadius(6)
                } else {
                    HStack {
                        TextField("Path", text: $storagePath)
                            .textFieldStyle(.plain)
                            .font(.system(.body, design: .monospaced))
                            .padding(12)
                            .background(Color("GunmetalLight"))
                            .cornerRadius(6)

                        Button("BROWSE") {
                            selectFolder()
                        }
                        .font(.system(.caption, design: .monospaced))
                        .buttonStyle(BorderedButtonStyle())
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("DIRECTORY STRUCTURE")
                        .font(.system(.caption2, design: .monospaced))
                        .fontWeight(.semibold)
                        .tracking(1)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 4) {
                        FolderItem(name: "/recordings", description: "Audio files")
                        FolderItem(name: "/transcripts", description: "Markdown transcripts")
                        FolderItem(name: "/summaries", description: "AI summaries")
                        FolderItem(name: "/templates", description: "Prompt templates")
                    }
                }
                .padding(.top, 8)
            }
            .frame(maxWidth: 400)

            Text("All files stored as plain text. Fully portable.")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)

            Spacer()

            Button(action: {
                saveSettings()
                onContinue()
            }) {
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
        .onAppear {
            storagePath = SettingsStore.shared.storageLocation ?? ""
            useDefaultLocation = storagePath.isEmpty
        }
    }

    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = "Select"

        if panel.runModal() == .OK, let url = panel.url {
            storagePath = url.path
        }
    }

    private func saveSettings() {
        if useDefaultLocation {
            SettingsStore.shared.storageLocation = nil
        } else if !storagePath.isEmpty {
            SettingsStore.shared.storageLocation = storagePath
        }

        FileManager.default.setupHardcopyDirectories()
        FileManager.default.copyDefaultTemplatesIfNeeded()
    }
}

struct FolderItem: View {
    let name: String
    let description: String

    var body: some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.accent)
            Text("—")
                .foregroundStyle(.secondary)
            Text(description)
                .font(.system(.caption, design: .default))
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    StorageLocationView(onContinue: {})
        .frame(width: 620, height: 680)
}
