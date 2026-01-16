import Foundation

struct Template: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let content: String
    var fileURL: URL?

    static func == (lhs: Template, rhs: Template) -> Bool {
        lhs.id == rhs.id
    }
}

extension Template {
    static let defaultTemplate = Template(
        id: "default",
        name: "General",
        content: """
        You are a helpful assistant that creates clear, organized summaries of audio transcripts. Given the transcript, create a summary that includes:

        1. **Overview**: What is this recording about?
        2. **Key Points**: Main topics and important information
        3. **Notable Details**: Specific facts, names, dates, or numbers mentioned
        4. **Conclusions**: Any conclusions, decisions, or outcomes

        Keep the summary clear and well-organized.
        """,
        fileURL: nil
    )
}
