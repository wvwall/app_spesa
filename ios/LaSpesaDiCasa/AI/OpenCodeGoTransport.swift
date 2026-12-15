import Foundation

/// OpenCode Go (subscription): an OpenAI-compatible Chat Completions API, authenticated with the
/// console key as a Bearer token. Model ids change over time, so the model comes from the plan's
/// live catalog; without a choice the app picks a cheap "flash"-class model on first use.
struct OpenCodeGoTransport: AITransport {
    /// The current documented base first, then the one older integrations still use. A 404 that
    /// is not about the model means the route is not there: the next base is tried.
    static let basi = [
        "https://opencode.ai/inference/go/openai/v1",
        "https://opencode.ai/zen/go/v1",
    ]

    var session: URLSession = .shared
    var apiKey: () -> String? = { KeychainStore.apiKey(.opencodeGo) }

    /// The base that answered last, tried first from then on (for this run of the app).
    private static var baseFunzionante: String?
    /// Models whose upstream refused `json_schema` in this run: they go straight to JSON mode.
    private static var senzaSchema: Set<String> = []

    // MARK: - Generation

    func generateJSON(sistema: String, prompt: String, schema: AISchema, temperature: Double) async throws -> Data {
        guard let key = apiKey(), !key.isEmpty else { throw AIError.apiKeyRequired }
        let modello = try await modelloDaUsare()
        let formato = schema.jsonSchema
        // The schema also goes in the text: models that only honour JSON mode still follow it.
        let messaggi: [[String: Any]] = [
            ["role": "system", "content": sistema],
            ["role": "user", "content": "\(prompt)\n\nRispondi con un solo oggetto JSON conforme a questo schema:\n\(Self.testoJSON(formato))"],
        ]
        var conSchema = !Self.senzaSchema.contains(modello)
        for _ in 0..<2 {
            let formatoRisposta: [String: Any]
            if conSchema {
                let jsonSchema: [String: Any] = ["name": "risposta", "strict": false, "schema": formato]
                formatoRisposta = ["type": "json_schema", "json_schema": jsonSchema]
            } else {
                formatoRisposta = ["type": "json_object"]
            }
            let body: [String: Any] = [
                "model": modello,
                "messages": messaggi,
                "temperature": temperature,
                "response_format": formatoRisposta,
            ]
            let r = try await invia("chat/completions", metodo: "POST", body: body, key: key)
            if (200..<300).contains(r.status) { return try Self.contenutoJSON(r.json) }
            let messaggio = Self.messaggio(r.json)
            // Some upstreams (DeepSeek's own API among them) accept JSON mode but not schemas.
            if conSchema && r.status == 400 && Self.rifiutaSchema(messaggio) {
                Self.senzaSchema.insert(modello)
                conSchema = false
                continue
            }
            throw Self.errore(status: r.status, messaggio: messaggio, modello: modello, key: key)
        }
        throw AIError.message("Il piatto non è arrivato. Riprova o componilo a mano.")
    }

    /// The JSON text of the answer: `choices[0].message.content`, without code fences or any text
    /// around the object (models in plain JSON mode sometimes add them).
    static func contenutoJSON(_ json: [String: Any]?) throws -> Data {
        let scelta = (json?["choices"] as? [[String: Any]])?.first
        if (scelta?["finish_reason"] as? String) == "length" {
            throw AIError.message("La risposta si è interrotta a metà. Riprova.")
        }
        let messaggio = scelta?["message"] as? [String: Any]
        var testo = (messaggio?["content"] as? String) ?? ""
        if testo.isEmpty, let parti = messaggio?["content"] as? [[String: Any]] {
            testo = parti.compactMap { $0["text"] as? String }.joined()
        }
        guard let inizio = testo.firstIndex(of: "{"), let fine = testo.lastIndex(of: "}"), inizio < fine,
              let data = String(testo[inizio...fine]).data(using: .utf8) else {
            throw AIError.message("La risposta AI è vuota.")
        }
        return data
    }

    // MARK: - Models

    /// The plan's chat models from the live catalog (`GET /models`), cheap ones first.
    func catalogo() async throws -> [String] {
        guard let key = apiKey(), !key.isEmpty else { throw AIError.apiKeyRequired }
        let r = try await invia("models", metodo: "GET", body: nil, key: key)
        guard (200..<300).contains(r.status) else {
            if r.status == 401 || r.status == 403 { throw Self.chiaveNonValida }
            throw AIError.message("Non riesco a leggere i modelli del tuo piano OpenCode Go. Riprova tra poco.")
        }
        let ids = (r.json?["data"] as? [[String: Any]])?.compactMap { $0["id"] as? String } ?? []
        return Self.compatibili(ids)
    }

    private func modelloDaUsare() async throws -> String {
        if let scelto = AISettings.opencodeModel, !scelto.isEmpty { return scelto }
        let modelli = try await catalogo()
        guard let consigliato = Self.consigliato(tra: modelli) else {
            throw AIError.message("Scegli un modello OpenCode Go in Opzioni › Assistente AI.")
        }
        AISettings.opencodeModel = consigliato
        return consigliato
    }

    private static func parti(_ id: String) -> [String] {
        id.lowercased().split { "-._/: ".contains($0) }.map(String.init)
    }

    /// "Flash"-class models: plenty for proposing a dish or sorting a list, and they use very
    /// little of the plan's limits. Matched on whole name parts, so "minimax" is not "mini".
    static func economico(_ id: String) -> Bool {
        !Set(parti(id)).isDisjoint(with: ["flash", "mini", "lite", "nano", "air", "small", "turbo", "fast"])
    }

    /// Free promotional models: temporary, and they may keep what is sent to them.
    static func gratuito(_ id: String) -> Bool {
        parti(id).contains("free") || id.lowercased() == "big-pickle"
    }

    /// Chat models only (no image, embedding or audio ones), without duplicates, cheap ones first.
    static func compatibili(_ ids: [String]) -> [String] {
        let nonChat: Set<String> = ["image", "images", "embed", "embedding", "embeddings", "tts", "whisper",
                                    "video", "audio", "transcribe", "speech"]
        var visti = Set<String>()
        let validi = ids.filter { id in
            !id.isEmpty && visti.insert(id).inserted && Set(parti(id)).isDisjoint(with: nonChat)
        }
        let ordina: ([String]) -> [String] = { lista in
            lista.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        }
        return ordina(validi.filter(economico)) + ordina(validi.filter { !economico($0) })
    }

    /// The model picked when the user has not chosen one: a cheap, non-free model, preferring the
    /// newest DeepSeek Flash (the plan's largest allowance), else the first cheap one.
    static func consigliato(tra ids: [String]) -> String? {
        let candidati = ids.filter { economico($0) && !gratuito($0) }
        let deepseek = candidati.filter { $0.lowercased().hasPrefix("deepseek") }
            .max { $0.localizedStandardCompare($1) == .orderedAscending }
        return deepseek ?? candidati.first
    }

    // MARK: - Transport

    private struct Risposta {
        var status: Int
        var json: [String: Any]?
    }

    private func invia(_ percorso: String, metodo: String, body: [String: Any]?, key: String) async throws -> Risposta {
        var basi = Self.basi
        if let b = Self.baseFunzionante, let i = basi.firstIndex(of: b) {
            basi.remove(at: i)
            basi.insert(b, at: 0)
        }
        var ultima = Risposta(status: 0, json: nil)
        for base in basi {
            guard let url = URL(string: "\(base)/\(percorso)") else { continue }
            var request = URLRequest(url: url)
            request.httpMethod = metodo
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            request.timeoutInterval = 60
            if let body {
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try JSONSerialization.data(withJSONObject: body)
            }
            let (data, response): (Data, URLResponse)
            do {
                (data, response) = try await session.data(for: request)
            } catch let error as URLError {
                throw Self.erroreDiRete(error)
            }
            ultima = Risposta(status: (response as? HTTPURLResponse)?.statusCode ?? 0,
                              json: (try? JSONSerialization.jsonObject(with: data)) as? [String: Any])
            if ultima.status == 404 && !Self.messaggio(ultima.json).localizedCaseInsensitiveContains("model") { continue }
            Self.baseFunzionante = base
            return ultima
        }
        return ultima
    }

    private static func erroreDiRete(_ error: URLError) -> any Error {
        switch error.code {
        case .cancelled:
            return CancellationError()
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
            return AIError.message("Serve la connessione per generare. Il resto dell'app funziona anche offline.")
        case .timedOut:
            return AIError.message("OpenCode Go non ha risposto in tempo. Riprova.")
        default:
            return AIError.message("Non riesco a raggiungere OpenCode Go. Riprova tra poco.")
        }
    }

    static func messaggio(_ json: [String: Any]?) -> String {
        if let err = json?["error"] as? [String: Any], let m = err["message"] as? String { return m }
        if let m = json?["error"] as? String { return m }
        return (json?["message"] as? String) ?? ""
    }

    private static func rifiutaSchema(_ messaggio: String) -> Bool {
        let m = messaggio.lowercased()
        return ["response_format", "response format", "json_schema", "schema"].contains { m.contains($0) }
    }

    private static let chiaveNonValida = AIError.message(
        "La chiave OpenCode Go non è valida o l'abbonamento non è attivo. Controlla in Opzioni.")

    private static func modelloNonDisponibile(_ modello: String) -> AIError {
        .message("Il modello “\(modello)” non è disponibile nel tuo piano OpenCode Go. Scegline un altro in Opzioni › Assistente AI.")
    }

    private static func errore(status: Int, messaggio: String, modello: String, key: String) -> AIError {
        let m = messaggio.lowercased()
        switch status {
        case 401, 403:
            return m.contains("model") ? modelloNonDisponibile(modello) : chiaveNonValida
        case 404:
            return modelloNonDisponibile(modello)
        case 400 where m.contains("model"):
            return modelloNonDisponibile(modello)
        case 402, 429:
            return .message("Hai raggiunto il limite di utilizzo del piano OpenCode Go. Riprova più tardi.")
        case 500...:
            return .message("OpenCode Go non risponde in questo momento. Riprova tra poco.")
        default:
            let testo = messaggio.isEmpty ? "Il piatto non è arrivato. Riprova o componilo a mano." : messaggio
            return .message(testo.replacingOccurrences(of: key, with: "[redacted]"))
        }
    }

    private static func testoJSON(_ oggetto: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: oggetto, options: [.sortedKeys]) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}
