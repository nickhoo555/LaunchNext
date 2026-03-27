import Foundation

struct LiteLLMConfiguration {
    let baseURL: URL
    let apiKey: String
    let model: String
    let systemPrompt: String

    var chatCompletionsURL: URL {
        if baseURL.path.hasSuffix("/chat/completions") {
            return baseURL
        }
        return baseURL.appending(path: "chat/completions")
    }
}

enum AIClassificationError: LocalizedError {
    case invalidResponse
    case emptyContent

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The AI service returned an invalid response."
        case .emptyContent:
            return "The AI service returned an empty classification result."
        }
    }
}

final class AIClassificationService {
    private struct ChatCompletionRequest: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let messages: [Message]
        let temperature: Double
        let response_format: ResponseFormat?

        struct ResponseFormat: Encodable {
            let type: String
        }
    }

    private struct ChatCompletionResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String
            }

            let message: Message
        }

        let choices: [Choice]
    }

    private struct ClassificationPayload: Decodable {
        let tags: [String]
    }

    private let configuration: LiteLLMConfiguration
    private let session: URLSession

    init(configuration: LiteLLMConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    func classify(app: AppInfo, knownTags: [String]) async throws -> [String] {
        let bundleIdentifier = Bundle(url: app.url)?.bundleIdentifier ?? ""
        let existingTags = knownTags.isEmpty ? "None" : knownTags.joined(separator: ", ")
        let systemPrompt = configuration.systemPrompt
            .replacingOccurrences(of: "{{existing_tags}}", with: existingTags)
            .replacingOccurrences(of: "{{app_name}}", with: app.name)
            .replacingOccurrences(of: "{{bundle_id}}", with: bundleIdentifier)
            .replacingOccurrences(of: "{{app_path}}", with: app.url.path)

        let userPrompt = """
        App name: \(app.name)
        Bundle identifier: \(bundleIdentifier)
        Bundle path: \(app.url.path)
        """

        let requestBody = ChatCompletionRequest(
            model: configuration.model,
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: userPrompt)
            ],
            temperature: 0.2,
            response_format: .init(type: "json_object")
        )

        var request = URLRequest(url: configuration.chatCompletionsURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, 200..<300 ~= httpResponse.statusCode else {
            throw AIClassificationError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        guard let content = decoded.choices.first?.message.content else {
            throw AIClassificationError.emptyContent
        }

        let payload = try decodePayload(from: content)
        let normalized = payload.tags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if normalized.isEmpty {
            throw AIClassificationError.emptyContent
        }

        var seen = Set<String>()
        return normalized.filter { seen.insert($0.lowercased()).inserted }
    }

    private func decodePayload(from content: String) throws -> ClassificationPayload {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if let direct = trimmed.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(ClassificationPayload.self, from: direct) {
            return decoded
        }

        let cleaned = trimmed
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleaned.data(using: .utf8) else {
            throw AIClassificationError.invalidResponse
        }
        return try JSONDecoder().decode(ClassificationPayload.self, from: data)
    }
}
