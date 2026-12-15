import SwiftUI

/// Port of components/ai/GeminiKeySheet.tsx, for either service: the key goes to the Keychain and
/// the service it belongs to becomes the active one.
struct AIKeySheet: View {
    @Environment(\.palette) private var palette
    var onClose: () -> Void
    var onSaved: () -> Void
    @State private var provider: AIProvider
    @State private var apiKey = ""
    @State private var errore: String?
    @FocusState private var focused: Bool

    init(provider: AIProvider = AISettings.provider, onClose: @escaping () -> Void, onSaved: @escaping () -> Void) {
        _provider = State(initialValue: provider)
        self.onClose = onClose
        self.onSaved = onSaved
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                SheetHeader(title: "Attiva i suggerimenti AI", intro: intro)
                HighlightSegmented(options: AIProvider.allCases.map { ($0, $0.nome) }, selection: $provider)
                    .onChange(of: provider) { errore = nil }
                if let url = provider.urlChiave {
                    Link(provider == .gemini ? "Crea una chiave Gemini ↗\u{FE0E}" : "Crea una chiave nella console OpenCode ↗\u{FE0E}",
                         destination: url)
                        .appText(13.5, .bold)
                        .foregroundStyle(palette.biro)
                }
                Text("Chiave API").appText(13, .bold).foregroundStyle(palette.textBody)
                SecureField("Incolla la chiave qui", text: $apiKey)
                    .appText(14)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.password)
                    .focused($focused)
                    .padding(12)
                    .background(palette.surfaceCard, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(focused ? palette.biro : palette.borderQuiet))
                    .onSubmit(save)
                if let errore { StatusText(text: errore, kind: .error) }
                Text("La chiave resta su questo dispositivo, nel portachiavi, e viene usata solo per collegarsi a \(provider.nome).")
                    .appText(12.5).foregroundStyle(palette.textSecondary)
                Button("Salva e continua", action: save)
                    .buttonStyle(.paper)
                    .disabled(apiKey.trimmingCharacters(in: .whitespaces).isEmpty)
                Button("Non ora", action: onClose).buttonStyle(.paperGhost)
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private var intro: String {
        switch provider {
        case .gemini:
            "Aggiungi la tua chiave Google Gemini. Puoi continuare a usare l’app anche senza."
        case .opencodeGo:
            "Usa la chiave del tuo abbonamento OpenCode Go. L’app sceglie un modello economico, che puoi cambiare in Opzioni."
        }
    }

    private func save() {
        do {
            try KeychainStore.saveApiKey(apiKey, for: provider)
            AISettings.provider = provider
            apiKey = ""
            onSaved()
        } catch {
            errore = error.localizedDescription
        }
    }
}
