import Foundation

enum ClaudeServiceError: Error, LocalizedError {
    case noAPIKey
    case invalidAPIKey
    case networkError(String)
    case rateLimited
    case serverError(Int)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "Claude API key is not configured"
        case .invalidAPIKey:
            return "Invalid Claude API key"
        case .networkError(let message):
            return "Network error: \(message)"
        case .rateLimited:
            return "Rate limited. Please try again later."
        case .serverError(let code):
            return "Server error (code: \(code))"
        case .invalidResponse:
            return "Invalid response from Claude API"
        }
    }
}

actor ClaudeService {
    private let apiKey: String?
    private let baseURL = URL(string: "https://api.anthropic.com/v1/messages")!
    private let model = "claude-sonnet-4-20250514"

    init(apiKey: String? = nil) {
        self.apiKey = apiKey ?? SettingsStore.shared.claudeAPIKey
    }

    // MARK: - Summarization

    func summarize(transcript: Transcript, template: Template) async throws -> Summary {
        guard let key = apiKey else {
            throw ClaudeServiceError.noAPIKey
        }

        let systemPrompt = template.content
        let userMessage = """
        Please summarize the following transcript:

        ---

        \(transcript.plainText)
        """

        let response = try await sendMessage(
            apiKey: key,
            systemPrompt: systemPrompt,
            userMessage: userMessage
        )

        return Summary(
            id: UUID(),
            date: Date(),
            templateUsed: template.name,
            content: response,
            linkedTranscriptFilename: nil
        )
    }

    // MARK: - Query

    func query(question: String, context: [Transcript]) async throws -> String {
        guard let key = apiKey else {
            throw ClaudeServiceError.noAPIKey
        }

        let contextText = context.map { transcript in
            """
            --- Transcript from \(formatDate(transcript.date)) ---
            \(transcript.plainText)
            """
        }.joined(separator: "\n\n")

        let systemPrompt = """
        You are a helpful assistant that answers questions based on transcript recordings. \
        Use the provided transcripts as context to answer the user's question accurately. \
        If the answer isn't found in the transcripts, say so clearly.
        """

        let userMessage = """
        Context (transcripts):

        \(contextText)

        ---

        Question: \(question)
        """

        return try await sendMessage(
            apiKey: key,
            systemPrompt: systemPrompt,
            userMessage: userMessage
        )
    }

    // MARK: - API Key Validation

    func validateKey() async throws -> Bool {
        guard let key = apiKey else {
            throw ClaudeServiceError.noAPIKey
        }

        // Send a minimal request to verify the key works
        let _ = try await sendMessage(
            apiKey: key,
            systemPrompt: "You are a helpful assistant.",
            userMessage: "Say 'OK' and nothing else.",
            maxTokens: 10
        )

        return true
    }

    // MARK: - HTTP Request

    private func sendMessage(
        apiKey: String,
        systemPrompt: String,
        userMessage: String,
        maxTokens: Int = 4096
    ) async throws -> String {
        var request = URLRequest(url: baseURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "system": systemPrompt,
            "messages": [
                ["role": "user", "content": userMessage]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ClaudeServiceError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200:
            return try parseResponse(data)
        case 401:
            throw ClaudeServiceError.invalidAPIKey
        case 429:
            throw ClaudeServiceError.rateLimited
        case 500...599:
            throw ClaudeServiceError.serverError(httpResponse.statusCode)
        default:
            throw ClaudeServiceError.networkError("HTTP \(httpResponse.statusCode)")
        }
    }

    private func parseResponse(_ data: Data) throws -> String {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstContent = content.first,
              let text = firstContent["text"] as? String else {
            throw ClaudeServiceError.invalidResponse
        }

        return text
    }

    // MARK: - Helpers

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}
