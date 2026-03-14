import Foundation

/// Communicates with a local (or remote) Ollama server.
/// Mirrors the C# OllamaClient.
final class OllamaClient: @unchecked Sendable {
    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 120
        cfg.timeoutIntervalForResource = 120
        return URLSession(configuration: cfg)
    }()

    private let localBase = "http://localhost:11434"

    // MARK: - Generate description

    func getDescription(
        imageBase64: String,
        question: String?,
        model: String?,
        activeProfile: Profile?,
        useExternal: Bool,
        externalIP: String?
    ) async -> String {
        let prompt = (question?.isEmpty == false ? question! : nil)
            ?? activeProfile?.defaultPrompt
            ?? "Beskriv det du ser här"
        let systemPrompt = activeProfile?.systemPrompt ?? ""
        let resolvedModel = model ?? activeProfile?.model ?? "llava"

        let baseURL = resolvedBaseURL(useExternal: useExternal, externalIP: externalIP)
        let url = URL(string: "\(baseURL)/api/generate")!

        let body: [String: Any] = [
            "model": resolvedModel,
            "system": systemPrompt,
            "prompt": prompt,
            "images": [imageBase64],
            "stream": false,
            "options": ["temperature": 0],
            "keep_alive": -1
        ]

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)

            let (data, _) = try await session.data(for: request)
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let response = json["response"] as? String {
                return response
            }
            return "Kunde inte tolka svar från AI-modellen."
        } catch {
            return "Fel vid kontakt med AI-modellen: \(error.localizedDescription)"
        }
    }

    // MARK: - List models

    func getModels(useExternal: Bool = false, externalIP: String? = nil) async -> [String] {
        let baseURL = resolvedBaseURL(useExternal: useExternal, externalIP: externalIP)
        // External servers sometimes use /api/models, local uses /api/tags
        let path = (useExternal && externalIP?.isEmpty == false) ? "/api/models" : "/api/tags"
        guard let url = URL(string: "\(baseURL)\(path)") else { return [] }

        do {
            let (data, _) = try await session.data(from: url)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let models = json["models"] as? [[String: Any]] else { return [] }
            return models.compactMap { $0["name"] as? String }
        } catch {
            return []
        }
    }

    // MARK: - Helpers

    private func resolvedBaseURL(useExternal: Bool, externalIP: String?) -> String {
        if useExternal, let ip = externalIP, !ip.isEmpty {
            return "http://\(ip):11434"
        }
        return localBase
    }
}
