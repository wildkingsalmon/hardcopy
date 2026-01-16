import SwiftUI
import AppKit

final class PostRecordingWindowController: NSWindowController {
    private let appState: AppState
    private let recordingURL: URL
    private let onComplete: (String, Template?) -> Void

    init(appState: AppState, recordingURL: URL, onComplete: @escaping (String, Template?) -> Void) {
        self.appState = appState
        self.recordingURL = recordingURL
        self.onComplete = onComplete

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 340),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )

        window.title = "SAVE RECORDING"
        window.center()
        window.isReleasedWhenClosed = false
        window.level = .floating

        super.init(window: window)

        let contentView = PostRecordingView(
            appState: appState,
            onSave: { [weak self] title, template in
                self?.onComplete(title, template)
                self?.close()
            },
            onCancel: { [weak self] in
                self?.close()
            }
        )

        window.contentView = NSHostingView(rootView: contentView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

struct PostRecordingView: View {
    let appState: AppState
    let onSave: (String, Template?) -> Void
    let onCancel: () -> Void

    @State private var title: String
    @State private var selectedTemplateID: String? = nil

    private var selectedTemplateName: String {
        if let id = selectedTemplateID,
           let template = appState.availableTemplates.first(where: { $0.id == id }) {
            return template.name
        }
        return "No summary"
    }

    init(appState: AppState, onSave: @escaping (String, Template?) -> Void, onCancel: @escaping () -> Void) {
        self.appState = appState
        self.onSave = onSave
        self.onCancel = onCancel

        // Default title is current date/time
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        self._title = State(initialValue: formatter.string(from: Date()))
    }

    var body: some View {
        VStack(spacing: 24) {
            // Header
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.accent)

                Text("RECORDING COMPLETE")
                    .font(.system(.headline, design: .monospaced))
                    .tracking(2)
            }
            .padding(.top, 8)

            // Form
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("TITLE")
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.semibold)
                        .tracking(1)
                        .foregroundStyle(.secondary)

                    TextField("Recording title", text: $title)
                        .textFieldStyle(.plain)
                        .font(.system(.body, design: .monospaced))
                        .padding(10)
                        .background(Color("GunmetalLight"))
                        .cornerRadius(6)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("SUMMARY")
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.semibold)
                        .tracking(1)
                        .foregroundStyle(.secondary)

                    Menu {
                        Button("No summary") {
                            selectedTemplateID = nil
                        }
                        Divider()
                        ForEach(appState.availableTemplates) { template in
                            Button(template.name) {
                                selectedTemplateID = template.id
                            }
                        }
                    } label: {
                        HStack {
                            Text(selectedTemplateName)
                                .font(.system(.body, design: .monospaced))
                                .foregroundColor(.white)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .background(Color("GunmetalLight"))
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)

            Spacer()

            // Buttons
            HStack(spacing: 12) {
                Button(action: onCancel) {
                    Text("CANCEL")
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    let template = appState.availableTemplates.first { $0.id == selectedTemplateID }
                    print("DEBUG: selectedTemplateID = \(String(describing: selectedTemplateID))")
                    print("DEBUG: template = \(String(describing: template?.name))")
                    print("DEBUG: available templates = \(appState.availableTemplates.map { $0.id })")
                    onSave(title, template)
                } label: {
                    Text("SAVE")
                        .font(.system(.body, design: .monospaced))
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(title.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 400, height: 340)
        .background(Color("Gunmetal"))
        .preferredColorScheme(.dark)
    }
}

#Preview {
    PostRecordingView(
        appState: AppState(),
        onSave: { _, _ in },
        onCancel: {}
    )
}
