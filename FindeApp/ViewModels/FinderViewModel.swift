import Foundation
import SwiftData
import SwiftUI

@MainActor
final class FinderViewModel: ObservableObject {
    @Published var inputText = ""
    @Published var liveTranscript = ""
    @Published var lastAnswer = "Sprich oder tippe einen Satz, zum Beispiel: Ich habe die Gürtellochpresse im Gartenhaus abgelegt."
    @Published var statusMessage = "Bereit"
    @Published var isRecording = false
    @Published var searchResults: [SearchResult] = []

    private let parser = IntentParser()
    private let searchService = SearchService()
    private let speaker = AnswerSpeaker()
    private let speechService = SpeechService()

    func submitTypedInput(modelContext: ModelContext, items: [StoredItem]) {
        let text = inputText
        inputText = ""
        handle(text, modelContext: modelContext, items: items, shouldSpeak: true)
    }

    func toggleRecording(modelContext: ModelContext, items: [StoredItem]) {
        if isRecording {
            let transcript = liveTranscript
            speechService.stopTranscribing()
            isRecording = false
            statusMessage = "Aufnahme beendet"

            if !transcript.trimmedForStorage.isEmpty {
                handle(transcript, modelContext: modelContext, items: items, shouldSpeak: true)
            }
            return
        }

        Task {
            do {
                try await speechService.requestPermissions()
                try speechService.startTranscribing { [weak self] partial in
                    self?.liveTranscript = partial
                    self?.statusMessage = "Ich hoere zu..."
                } onFinal: { [weak self] finalTranscript in
                    self?.isRecording = false
                    self?.handle(finalTranscript, modelContext: modelContext, items: items, shouldSpeak: true)
                }

                isRecording = true
                liveTranscript = ""
                statusMessage = "Ich hoere zu..."
            } catch {
                isRecording = false
                statusMessage = error.localizedDescription
                lastAnswer = error.localizedDescription
            }
        }
    }

    func handle(
        _ text: String,
        modelContext: ModelContext,
        items: [StoredItem],
        shouldSpeak: Bool
    ) {
        let command = text.trimmedForStorage
        guard !command.isEmpty else {
            lastAnswer = "Ich habe keine Eingabe erkannt."
            statusMessage = "Keine Eingabe"
            return
        }

        switch parser.parse(command) {
        case let .storeItem(itemName, location, originalText):
            storeItem(
                named: itemName,
                location: location,
                originalText: originalText,
                modelContext: modelContext,
                existingItems: storedItems(from: modelContext, fallback: items)
            )

        case let .findItem(query, _):
            findItem(matching: query, in: storedItems(from: modelContext, fallback: items), shouldSpeak: shouldSpeak)

        case .unknown:
            lastAnswer = "Das habe ich noch nicht verstanden. Versuche: Ich habe die Gürtellochpresse im Gartenhaus abgelegt."
            statusMessage = "Nicht verstanden"
            searchResults = []
            if shouldSpeak {
                speaker.speak(lastAnswer)
            }
        }
    }

    private func storeItem(
        named itemName: String,
        location: String,
        originalText: String,
        modelContext: ModelContext,
        existingItems: [StoredItem]
    ) {
        let normalizedName = TextNormalizer.normalizedSearchText(itemName)

        if let existingItem = existingItems.first(where: { $0.normalizedName == normalizedName }) {
            existingItem.updateLocation(location, context: originalText)
            lastAnswer = "Alles klar. Ich habe aktualisiert: \(existingItem.name) liegt \(existingItem.locationText)."
        } else {
            let item = StoredItem(name: itemName, locationText: location, contextText: originalText)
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

    private func findItem(matching query: String, in items: [StoredItem], shouldSpeak: Bool) {
        searchResults = searchService.rankedMatches(for: query, in: items)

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
}
