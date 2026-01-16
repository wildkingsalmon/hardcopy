import SwiftUI

struct QueryResultView: View {
    let answer: String
    let sources: [Recording]
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(.accent)
                Text("Answer")
                    .font(.headline)

                Spacer()

                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            // Answer content
            ScrollView {
                Text(answer)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Sources
            if !sources.isEmpty {
                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Sources")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ForEach(sources) { source in
                        SourceRow(recording: source)
                    }
                }
            }

            // Actions
            HStack {
                Button("Copy Answer") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(answer, forType: .string)
                }
                .buttonStyle(.bordered)

                Spacer()
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct SourceRow: View {
    let recording: Recording

    var body: some View {
        Button {
            if let url = recording.transcriptURL {
                NSWorkspace.shared.open(url)
            }
        } label: {
            HStack {
                Image(systemName: "doc.text")
                    .foregroundStyle(.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text(recording.displayName)
                        .font(.caption)
                    Text(recording.formattedDate)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    QueryResultView(
        answer: "Based on your recordings, the meeting discussed three main topics: project timeline adjustments, budget allocations for Q2, and the new marketing strategy. The team agreed to extend the deadline by two weeks and increase the marketing budget by 15%.",
        sources: [
            Recording(
                id: UUID(),
                audioURL: URL(fileURLWithPath: "/tmp/test.m4a"),
                date: Date(),
                duration: 1234,
                source: .microphone,
                transcriptURL: URL(fileURLWithPath: "/tmp/test.md")
            )
        ],
        onDismiss: {}
    )
    .frame(width: 500, height: 400)
}
