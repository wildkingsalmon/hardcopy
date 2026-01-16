import SwiftUI

@main
struct HardcopyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsWindow()
                .environment(appDelegate.appState)
        }

        MenuBarExtra {
            MenuBarView()
                .environment(appDelegate.appState)
        } label: {
            MenuBarIcon(isRecording: appDelegate.appState.isRecording)
        }
    }
}

struct MenuBarView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if appState.isRecording {
                Button {
                    Task { await appState.stopRecording() }
                } label: {
                    HStack {
                        Image(systemName: "stop.circle.fill")
                            .foregroundStyle(.red)
                        Text("Stop Recording")
                        Spacer()
                        Text(appState.formattedDuration)
                            .foregroundStyle(.secondary)
                    }
                }
                .keyboardShortcut("r", modifiers: [.command])
            } else {
                Button {
                    Task { await appState.startRecording() }
                } label: {
                    HStack {
                        Image(systemName: "record.circle")
                        Text("Start Recording")
                    }
                }
                .keyboardShortcut("r", modifiers: [.command])
            }

            Divider()

            if !appState.recentRecordings.isEmpty {
                Text("Recent Recordings")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)

                ForEach(appState.recentRecordings.prefix(5)) { recording in
                    Button {
                        appState.openRecording(recording)
                    } label: {
                        HStack {
                            Image(systemName: "doc.text")
                            Text(recording.displayName)
                            Spacer()
                            Text(recording.formattedDate)
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                }

                Divider()
            }

            Menu("Input Source") {
                Button {
                    appState.selectedInputSource = .microphone
                } label: {
                    HStack {
                        if appState.selectedInputSource == .microphone {
                            Image(systemName: "checkmark")
                        }
                        Text("Microphone")
                    }
                }

                Button {
                    appState.selectedInputSource = .systemAudio
                } label: {
                    HStack {
                        if appState.selectedInputSource == .systemAudio {
                            Image(systemName: "checkmark")
                        }
                        Text("System Audio")
                    }
                }
            }

            Menu("Template") {
                ForEach(appState.availableTemplates) { template in
                    Button {
                        appState.selectedTemplate = template
                    } label: {
                        HStack {
                            if appState.selectedTemplate?.id == template.id {
                                Image(systemName: "checkmark")
                            }
                            Text(template.name)
                        }
                    }
                }
            }

            Divider()

            Button {
                appState.openHardcopyFolder()
            } label: {
                HStack {
                    Image(systemName: "folder")
                    Text("Open Hardcopy Folder")
                }
            }

            Button {
                appState.showQueryWindow()
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text("Ask Hardcopy...")
                }
            }
            .keyboardShortcut("f", modifiers: [.command, .shift])

            SettingsLink {
                HStack {
                    Image(systemName: "gear")
                    Text("Settings...")
                }
            }
            .keyboardShortcut(",", modifiers: [.command])

            Divider()

            Button("Quit Hardcopy") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: [.command])
        }
        .frame(width: 280)
    }
}
