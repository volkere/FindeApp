import Foundation
import SwiftData
import SwiftUI

enum VoiceRecordingMode {
    case automatic
    case question
}

@MainActor
final class FinderViewModel: ObservableObject {
    @Published var inputText = ""
    @Published var liveTranscript = ""
    @Published var lastAnswer = "Sprich oder tippe einen Satz, zum Beispiel: Ich habe die Gürtellochpresse im Gartenhaus abgelegt."
    @Published var statusMessage = "Bereit"
    @Published var understandingMode = "Regelbasierter Modus"
    @Published var isRecording = false
    @Published var recordingMode: VoiceRecordingMode?
    @Published var searchResults: [SearchResult] = []

    private let parser = IntentParser()
    private let understandingService: any UnderstandingServiceProtocol
    private let searchService = SearchService()
    private let speaker = AnswerSpeaker()
    private let speechService = SpeechService()

    init() {
        let understandingService = LocalUnderstandingService()
        self.understandingService = understandingService
        self.understandingMode = understandingService.statusDescription
    }

    init(understandingService: any UnderstandingServiceProtocol) {
        self.understandingService = understandingService
        self.understandingMode = understandingService.statusDescription
    }

    func submitTypedInput(modelContext: ModelContext, items: [StoredItem]) {
        let text = inputText
        inputText = ""
        Task {
            await handle(text, modelContext: modelContext, items: items, shouldSpeak: true)
        }
    }

    func toggleRecording(modelContext: ModelContext, items: [StoredItem]) {
        toggleRecording(mode: .automatic, modelContext: modelContext, items: items)
    }

    func toggleQuestionRecording(modelContext: ModelContext, items: [StoredItem]) {
        toggleRecording(mode: .question, modelContext: modelContext, items: items)
    }

    private func toggleRecording(mode: VoiceRecordingMode, modelContext: ModelContext, items: [StoredItem]) {
        if isRecording {
            let activeMode = recordingMode ?? mode
            let transcript = liveTranscript
            speechService.stopTranscribing()
            isRecording = false
            recordingMode = nil
            statusMessage = "Aufnahme beendet"

            if !transcript.trimmedForStorage.isEmpty {
                Task {
                    await handleVoiceTranscript(transcript, mode: activeMode, modelContext: modelContext, items: items)
                }
            }
            return
        }

        Task {
            do {
                try await speechService.requestPermissions()
                try speechService.startTranscribing(contextualStrings: speechContext(from: items)) { [weak self] partial in
                    self?.liveTranscript = partial
                    self?.statusMessage = mode == .question ? "Ich hoere deine Frage..." : "Ich hoere zu..."
                } onFinal: { [weak self] finalTranscript in
                    let activeMode = self?.recordingMode ?? mode
                    self?.isRecording = false
                    self?.recordingMode = nil
                    Task {
                        await self?.handleVoiceTranscript(finalTranscript, mode: activeMode, modelContext: modelContext, items: items)
                    }
                }

                isRecording = true
                recordingMode = mode
                liveTranscript = ""
                statusMessage = mode == .question ? "Ich hoere deine Frage..." : "Ich hoere zu..."
            } catch {
                isRecording = false
                recordingMode = nil
                statusMessage = error.localizedDescription
                lastAnswer = error.localizedDescription
            }
        }
    }

    private func handleVoiceTranscript(
        _ text: String,
        mode: VoiceRecordingMode,
        modelContext: ModelContext,
        items: [StoredItem]
    ) async {
        switch mode {
        case .automatic:
            await handle(text, modelContext: modelContext, items: items, shouldSpeak: true)
        case .question:
            await handleQuestion(text, modelContext: modelContext, items: items, shouldSpeak: true)
        }
    }

    func handle(
        _ text: String,
        modelContext: ModelContext,
        items: [StoredItem],
        shouldSpeak: Bool
    ) async {
        let command = text.trimmedForStorage
        guard !command.isEmpty else {
            lastAnswer = "Ich habe keine Eingabe erkannt."
            statusMessage = "Keine Eingabe"
            return
        }

        let understandingResult = await understandingService.understand(command)
        understandingMode = understandingResult.modeDescription
        let intent = understandingResult.intent ?? parser.parse(command)

        switch intent {
        case let .storeItem(itemName, location, originalText, aliases):
            storeItem(
                named: itemName,
                location: location,
                aliases: aliases,
                originalText: originalText,
                modelContext: modelContext,
                existingItems: storedItems(from: modelContext, fallback: items)
            )

        case let .findItem(query, _, aliases):
            findItem(
                matching: query,
                aliases: aliases,
                in: storedItems(from: modelContext, fallback: items),
                shouldSpeak: shouldSpeak
            )

        case .unknown:
            lastAnswer = "Das habe ich noch nicht verstanden. Versuche: Ich habe die Gürtellochpresse im Gartenhaus abgelegt."
            statusMessage = "Nicht verstanden"
            searchResults = []
            if shouldSpeak {
                speaker.speak(lastAnswer)
            }
        }
    }

    private func handleQuestion(
        _ text: String,
        modelContext: ModelContext,
        items: [StoredItem],
        shouldSpeak: Bool
    ) async {
        let command = text.trimmedForStorage
        guard !command.isEmpty else {
            lastAnswer = "Ich habe keine Frage erkannt."
            statusMessage = "Keine Frage"
            return
        }

        let understandingResult = await understandingService.understand(command)
        understandingMode = understandingResult.modeDescription
        let intent = understandingResult.intent ?? parser.parse(command)

        if case let .findItem(query, _, aliases) = intent {
            findItem(
                matching: query,
                aliases: aliases,
                in: storedItems(from: modelContext, fallback: items),
                shouldSpeak: shouldSpeak
            )
        } else {
            findItem(
                matching: command,
                aliases: [],
                in: storedItems(from: modelContext, fallback: items),
                shouldSpeak: shouldSpeak
            )
        }
    }

    private func storeItem(
        named itemName: String,
        location: String,
        aliases: [String],
        originalText: String,
        modelContext: ModelContext,
        existingItems: [StoredItem]
    ) {
        let normalizedName = TextNormalizer.normalizedSearchText(itemName)

        if let existingItem = existingItems.first(where: { $0.normalizedName == normalizedName }) {
            existingItem.updateLocation(location, context: originalText, aliases: aliases)
            lastAnswer = "Alles klar. Ich habe aktualisiert: \(existingItem.name) liegt \(existingItem.locationText)."
        } else {
            let item = StoredItem(name: itemName, locationText: location, contextText: originalText, aliases: aliases)
            modelContext.insert(item)
            lastAnswer = "Alles klar. Ich merke mir: \(item.name) liegt \(item.locationText)."
        }

        do {
            try modelContext.save()
            statusMessage = "Gespeichert"
            searchResults = []
            speaker.speak(lastAnswer)
        } catch {
            lastAnswer = "Ich konnte den Ort nicht speichern: \(error.localizedDescription)"
            statusMessage = "Speichern fehlgeschlagen"
        }
    }

    private func findItem(matching query: String, aliases: [String], in items: [StoredItem], shouldSpeak: Bool) {
        searchResults = searchService.rankedMatches(for: query, aliases: aliases, in: items)

        guard let bestResult = searchResults.first else {
            lastAnswer = searchService.answer(for: nil)
            statusMessage = "Nichts gefunden"
            if shouldSpeak {
                speaker.speak(lastAnswer)
            }
            return
        }

        if searchResults.count > 1, searchResults[1].score > 0.80 {
            let names = searchResults.prefix(3).map { $0.item.name }.joined(separator: ", ")
            lastAnswer = "Ich habe mehrere passende Dinge gefunden: \(names). Der beste Treffer: \(searchService.answer(for: bestResult))"
        } else {
            lastAnswer = searchService.answer(for: bestResult)
        }

        statusMessage = "Gefunden"
        if shouldSpeak {
            speaker.speak(lastAnswer)
        }
    }

    private func storedItems(from modelContext: ModelContext, fallback items: [StoredItem]) -> [StoredItem] {
        let descriptor = FetchDescriptor<StoredItem>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )

        return (try? modelContext.fetch(descriptor)) ?? items
    }

    private func speechContext(from items: [StoredItem]) -> [String] {
        items.flatMap { item in
            [item.name, item.locationText] + item.aliases
        }
        .map(\.trimmedForStorage)
        .filter { !$0.isEmpty }
        .uniquedPreservingOrder()
    }
}
