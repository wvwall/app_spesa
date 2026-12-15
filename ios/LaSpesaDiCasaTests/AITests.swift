import Foundation
import Testing
@testable import LaSpesaDiCasa

/// Returns canned JSON answers in order and records the prompts it received.
private final class TransportFinto: AITransport {
    var risposte: [String]
    var prompts: [String] = []
    var schemi: [AISchema] = []

    init(_ risposte: [String]) { self.risposte = risposte }

    func generateJSON(sistema: String, prompt: String, schema: AISchema, temperature: Double) async throws -> Data {
        prompts.append(prompt)
        schemi.append(schema)
        return Data(risposte.removeFirst().utf8)
    }
}

@Suite("Servizi AI")
struct AITests {
    private let schemaEsempio = AISchema.oggetto([
        ("reparto", .testo(valori: ["Frutta", "Dispensa"])),
        ("passi", .lista(.testo(valori: nil), massimo: 6)),
        ("minuti", .numero),
    ], obbligatori: ["reparto", "passi"])

    @Test("lo schema per Gemini resta quello della Function")
    func schemaGemini() {
        let g = schemaEsempio.gemini
        #expect(g["type"] as? String == "OBJECT")
        #expect(g["required"] as? [String] == ["reparto", "passi"])
        let props = g["properties"] as? [String: Any]
        let reparto = props?["reparto"] as? [String: Any]
        #expect(reparto?["type"] as? String == "STRING")
        #expect(reparto?["format"] as? String == "enum")
        #expect(reparto?["enum"] as? [String] == ["Frutta", "Dispensa"])
        #expect((props?["passi"] as? [String: Any])?["maxItems"] as? String == "6")
        #expect((props?["minuti"] as? [String: Any])?["type"] as? String == "NUMBER")
    }

    @Test("lo schema per OpenCode Go è JSON Schema standard")
    func schemaJSON() {
        let j = schemaEsempio.jsonSchema
        #expect(j["type"] as? String == "object")
        #expect(j["additionalProperties"] as? Bool == false)
        let props = j["properties"] as? [String: Any]
        let reparto = props?["reparto"] as? [String: Any]
        #expect(reparto?["type"] as? String == "string")
        #expect(reparto?["format"] == nil)
        #expect((props?["passi"] as? [String: Any])?["maxItems"] as? Int == 6)
    }

    @Test("il JSON si estrae anche da un blocco di codice")
    func estrazione() throws {
        let messaggio: [String: Any] = ["role": "assistant", "content": "Ecco:\n```json\n{\"nome\": \"Minestrone\"}\n```"]
        let scelta: [String: Any] = ["message": messaggio, "finish_reason": "stop"]
        let risposta: [String: Any] = ["choices": [scelta]]
        let data = try OpenCodeGoTransport.contenutoJSON(risposta)
        #expect(String(decoding: data, as: UTF8.self) == "{\"nome\": \"Minestrone\"}")
    }

    @Test("una risposta troncata non viene presa per buona")
    func troncata() {
        let messaggio: [String: Any] = ["role": "assistant", "content": "{\"nome\": \"Mines"]
        let scelta: [String: Any] = ["message": messaggio, "finish_reason": "length"]
        let risposta: [String: Any] = ["choices": [scelta]]
        #expect(throws: AIError.self) { try OpenCodeGoTransport.contenutoJSON(risposta) }
    }

    @Test("dal catalogo sceglie un modello economico, non gratuito, preferendo DeepSeek Flash")
    func modelloConsigliato() {
        let catalogo = OpenCodeGoTransport.compatibili([
            "kimi-k3", "minimax-m4", "glm-5.3-flash", "deepseek-v4-flash", "deepseek-v4.1-flash",
            "deepseek-v4.1-flash-free", "qwen-image", "kimi-k3",
        ])
        #expect(!catalogo.contains("qwen-image"))
        #expect(catalogo.filter { $0 == "kimi-k3" }.count == 1)
        #expect(catalogo.first.map(OpenCodeGoTransport.economico) == true)
        #expect(OpenCodeGoTransport.consigliato(tra: catalogo) == "deepseek-v4.1-flash")
        #expect(OpenCodeGoTransport.consigliato(tra: ["kimi-k3", "qwen3.8-flash"]) == "qwen3.8-flash")
        #expect(OpenCodeGoTransport.consigliato(tra: ["kimi-k3", "minimax-m4"]) == nil)
    }

    @Test("economico e gratuito guardano le parti intere del nome")
    func classiModello() {
        #expect(OpenCodeGoTransport.economico("glm-4.5-air"))
        #expect(!OpenCodeGoTransport.economico("minimax-m4"))
        #expect(OpenCodeGoTransport.gratuito("mimo-v2.6-flash-free"))
        #expect(OpenCodeGoTransport.gratuito("big-pickle"))
        #expect(!OpenCodeGoTransport.gratuito("deepseek-v4.1-flash"))
    }

    @Test("un piatto con un allergene viene scartato e rigenerato, con qualsiasi servizio")
    func rigenerazioneAllergeni() async throws {
        let t = TransportFinto([
            #"{"nome":"Trofie con pinoli","procedimento":["Tosta i pinoli"],"porzioni":4,"ingredientiDaComprare":[]}"#,
            #"{"nome":"Minestrone","procedimento":["Taglia le verdure"],"porzioni":4,"minuti":40,"ingredientiDaComprare":[{"nome":"Zucchine","quantita":"2"}]}"#,
        ])
        let piatto = try await AIClient(transport: t).generateDish(ingredienti: [], vincoli: ["noci"], porzioni: 4, pasto: .cena)
        #expect(piatto.nome == "Minestrone")
        #expect(piatto.allergieVerificate == ["noci e frutta a guscio"])
        #expect(t.prompts.count == 2)
    }

    @Test("la classificazione riporta in Dispensa i reparti inventati")
    func classificazione() async throws {
        let t = TransportFinto([
            #"{"assegnazioni":[{"nome":"Detersivo","reparto":"Casa"},{"nome":"Mele","reparto":"Frutta"}]}"#,
        ])
        let r = try await AIClient(transport: t).classifyDepartments(ingredienti: ["Detersivo", "Mele"], reparti: ["Frutta", "Dispensa"])
        #expect(r.map(\.reparto) == ["Dispensa", "Frutta"])
        if case .oggetto(let proprieta, _) = t.schemi.first {
            #expect(proprieta.map { $0.0 } == ["assegnazioni"])
        } else {
            Issue.record("schema inatteso")
        }
    }
}
