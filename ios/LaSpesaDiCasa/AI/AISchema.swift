import Foundation

/// A response schema written once and rendered for each service: Gemini takes its OpenAPI subset
/// (upper-case types, `maxItems` as a string, enums as `format: enum`), OpenAI-compatible APIs
/// such as OpenCode Go take standard JSON Schema.
indirect enum AISchema {
    case oggetto([(String, AISchema)], obbligatori: [String])
    case lista(AISchema, massimo: Int?)
    case testo(valori: [String]?)
    case numero

    /// Gemini `responseSchema`.
    var gemini: [String: Any] {
        switch self {
        case .oggetto(let proprieta, let obbligatori):
            var props: [String: Any] = [:]
            for (nome, schema) in proprieta { props[nome] = schema.gemini }
            return ["type": "OBJECT", "properties": props, "required": obbligatori]
        case .lista(let items, let massimo):
            var out: [String: Any] = ["type": "ARRAY", "items": items.gemini]
            if let massimo { out["maxItems"] = String(massimo) }
            return out
        case .testo(let valori):
            guard let valori else { return ["type": "STRING"] }
            return ["type": "STRING", "format": "enum", "enum": valori]
        case .numero:
            return ["type": "NUMBER"]
        }
    }

    /// JSON Schema for `response_format` (objects accept no keys beyond the listed ones).
    var jsonSchema: [String: Any] {
        switch self {
        case .oggetto(let proprieta, let obbligatori):
            var props: [String: Any] = [:]
            for (nome, schema) in proprieta { props[nome] = schema.jsonSchema }
            return ["type": "object", "properties": props, "required": obbligatori, "additionalProperties": false]
        case .lista(let items, let massimo):
            var out: [String: Any] = ["type": "array", "items": items.jsonSchema]
            if let massimo { out["maxItems"] = massimo }
            return out
        case .testo(let valori):
            guard let valori else { return ["type": "string"] }
            return ["type": "string", "enum": valori]
        case .numero:
            return ["type": "number"]
        }
    }
}
