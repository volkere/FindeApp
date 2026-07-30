import Foundation
import FoundationModels

struct LocalUnderstandingResult {
    let intent: FinderIntent?
    let modeDescription: String
}

@MainActor
protocol UnderstandingServiceProtocol {
    var statusDescription: String { get }
    func understand(_ transcript: String) async -> LocalUnderstandingResult
}

@MainActor
final class LocalUnderstandingService: UnderstandingServiceProtocol {
    private let model = SystemLanguageModel.default
    private var session: LanguageModelSession?

    var statusDescription: String {
        availabilityDescription(for: model.availability)
    }

    func understand(_ transcript: String) async -> LocalUnderstandingResult {
        let text = transcript.trimmedForStorage
        guard !text.isEmpty else {
            return LocalUnderstandingResult(intent: nil, modeDescription: "Keine Eingabe")
        }

        guard model.availability == .available else {
            return LocalUnderstandingResult(intent: nil, modeDescription: statusDescription)
        }

        guard model.supportsLocale(Locale(identifier: "de-DE")) else {
            return LocalUnderstandingResult(intent: nil, modeDescription: "Lokales KI-Modell unterstuetzt Deutsch nicht")
        }

        do {
            let session = activeSession()
            let response = try await session.respond(to: prompt(for: text))
            let json = try extractJSONObject(from: response.content)
            let command = try JSONDecoder().decode(ParsedFinderCommand.self, from: Data(json.utf8))

            return LocalUnderstandingResult(
                intent: command.finderIntent(originalText: text),
                modeDescription: "Lokales KI-Verstehen aktiv"
            )
        } catch {
            return LocalUnderstandingResult(
                intent: nil,
                modeDescription: "Regelbasierter Modus"
            )
        }
    }

    private func activeSession() -> LanguageModelSession {
        if let session {
            return session
        }

        let session = LanguageModelSession(
            model: model,
            instructions: """
            Du bist die lokale Verstehensschicht der iOS-App Finde.
            Analysiere ein deutsches Transkript und gib ausschliesslich ein einzelnes JSON-Objekt zurueck.

            Erlaubte intent-Werte:
            - storeItem: Der Benutzer moechte einen Gegenstand mit Ort speichern.
            - findItem: Der Benutzer sucht einen Gegenstand.
            - unknown: Der Satz ist fuer diese App nicht eindeutig.

            Regeln:
            - Erfinde keine Gegenstaende und keine Orte.
            - itemName ist der konkrete Gegenstand.
            - location ist der konkrete Ablageort.
            - query ist der gesuchte Gegenstand oder eine sinnvolle Kurzform.
            - aliases enthaelt optionale Synonyme oder Umschreibungen aus dem Satz.
            - confidence liegt zwischen 0.0 und 1.0.
            - Bei Unsicherheit nutze unknown mit confidence unter 0.60.
            - Gib keine Markdown-Codebloecke aus.
            """
        )
        self.session = session
        return session
    }

    private func prompt(for transcript: String) -> String {
        """
        Transkript:
        \(transcript)

        JSON-Format fuer Speichern:
        {"intent":"storeItem","itemName":"...","location":"...","aliases":["..."],"confidence":0.0,"reason":"..."}

        JSON-Format fuer Suchen:
        {"intent":"findItem","query":"...","aliases":["..."],"confidence":0.0,"reason":"..."}

        JSON-Format fuer Unklar:
        {"intent":"unknown","confidence":0.0,"reason":"..."}
        """
    }

    private func extractJSONObject(from text: String) throws -> String {
        let cleaned = text
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmedForStorage

        guard
            let start = cleaned.firstIndex(of: "{"),
            let end = cleaned.lastIndex(of: "}"),
            start <= end
        else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "No JSON object found")
            )
        }

        return String(cleaned[start...end])
    }

    private func availabilityDescription(for availability: SystemLanguageModel.Availability) -> String {
        switch availability {
        case .available:
            return "Lokales KI-Verstehen aktiv"
        case .unavailable(.appleIntelligenceNotEnabled):
            return "Regelbasierter Modus: Apple Intelligence ist deaktiviert"
        case .unavailable(.deviceNotEligible):
            return "Regelbasierter Modus: Geraet nicht unterstuetzt"
        case .unavailable(.modelNotReady):
            return "Regelbasierter Modus: lokales KI-Modell noch nicht bereit"
        @unknown default:
            return "Regelbasierter Modus: lokales KI-Modell nicht verfuegbar"
        }
    }
}
