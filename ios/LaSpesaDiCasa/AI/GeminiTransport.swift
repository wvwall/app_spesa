import Foundation

/// Google Gemini, called directly from the device with the user's key (`x-goog-api-key`).
/// Unchanged from the original client: system prompt prepended to the user text, JSON schema
/// in `responseSchema`.
struct GeminiTransport: AITransport {
    static let model = "gemini-2.5-flash"
    var session: URLSession = .shared
    var apiKey: () -> String? = { KeychainStore.apiKey(.gemini) }

    func generateJSON(sistema: String, prompt: String, schema: AISchema, temperature: Double) async throws -> Data {
        guard let key = apiKey(), !key.isEmpty else { throw AIError.apiKeyRequired }
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(Self.model):generateContent") else {
            throw AIError.message("Il piatto non è arrivato. Riprova o componilo a mano.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.timeoutInterval = 60
        let body: [String: Any] = [
            "contents": [["parts": [["text": "\(sistema)\n\n\(prompt)"]]]],
            "generationConfig": [
                "responseMimeType": "application/json",
                "responseSchema": schema.gemini,
                "temperature": temperature,
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
            throw AIError.message("Serve la connessione per generare. Il resto dell'app funziona anche offline.")
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        guard (200..<300).contains(status) else {
            let err = json?["error"] as? [String: Any]
            let messaggio = (err?["message"] as? String) ?? "Il piatto non è arrivato. Riprova o componilo a mano."
            if status == 400 || status == 401 || status == 403,
               messaggio.localizedCaseInsensitiveContains("api key") {
                throw AIError.message("La chiave Gemini non è valida. Controllala in Opzioni.")
            }
            throw AIError.message(messaggio.replacingOccurrences(of: key, with: "[redacted]"))
        }
        guard let candidates = json?["candidates"] as? [[String: Any]],
              let content = candidates.first?["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let text = (parts.first?["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty, let out = text.data(using: .utf8) else {
            throw AIError.message("La risposta AI è vuota.")
        }
        return out
    }
}
