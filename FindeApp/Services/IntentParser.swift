import Foundation
import NaturalLanguage

enum FinderIntent: Equatable {
    case storeItem(itemName: String, location: String, originalText: String, aliases: [String])
    case findItem(query: String, originalText: String, aliases: [String])
    case unknown(originalText: String)
}

struct IntentParser {
    func parse(_ input: String) -> FinderIntent {
        let text = input.trimmedForStorage
        guard !text.isEmpty else {
            return .unknown(originalText: input)
        }

        if let storeIntent = parseStoreIntent(text) {
            return storeIntent
        }

        if let findIntent = parseFindIntent(text) {
            return findIntent
        }

        return .unknown(originalText: text)
    }

    private func parseStoreIntent(_ text: String) -> FinderIntent? {
        let patterns = [
            #"^\s*(?:ich\s+habe|ich\s+hab)\s+(.+?)\s+((?:in|ins|im|an|am|auf|bei|unter|neben|hinter|vor)\s+.+?)(?:\s+(?:abgelegt|gelegt|hingelegt|gestellt|verstaut|deponiert|getan|gepackt|geraeumt|geräumt))?\s*[.!?]?\s*$"#,
            #"^\s*(?:ich\s+lege|ich\s+stell(?:e)?|ich\s+packe|ich\s+raeume|ich\s+räume)\s+(.+?)\s+((?:in|ins|im|an|am|auf|bei|unter|neben|hinter|vor)\s+.+?)\s*[.!?]?\s*$"#,
            #"^\s*(?:merke\s+dir|merk\s+dir|speichere|notiere)\s*:?\s*(.+?)\s+(?:ist|liegt|steht)\s+((?:in|ins|im|an|am|auf|bei|unter|neben|hinter|vor)\s+.+?)\s*[.!?]?\s*$"#,
            #"^\s*(.+?)\s+(?:liegt|steht|ist)\s+((?:in|ins|im|an|am|auf|bei|unter|neben|hinter|vor)\s+.+?)\s*[.!?]?\s*$"#
        ]

        for pattern in patterns {
            guard let match = firstMatch(pattern: pattern, in: text), match.count == 2 else {
                continue
            }

            let itemName = cleanedItemName(match[0])
            let location = cleanedLocation(match[1])

            if !itemName.isEmpty, !location.isEmpty {
                return .storeItem(itemName: itemName, location: location, originalText: text, aliases: [])
            }
        }

        return nil
    }

    private func parseFindIntent(_ text: String) -> FinderIntent? {
        let patterns = [
            #"^\s*wo\s+(?:ist|sind|liegt|liegen|steht|stehen)\s+(?:der|die|das|den|dem|ein|eine|einen|mein|meine|meinen|meinem)?\s*(.+?)\s*[?!.]?\s*$"#,
            #"^\s*wo\s+habe\s+ich\s+(?:der|die|das|den|dem|ein|eine|einen|mein|meine|meinen|meinem)?\s*(.+?)\s+(?:abgelegt|gelegt|hingelegt|gestellt|verstaut|deponiert)\s*[?!.]?\s*$"#,
            #"^\s*(?:ich\s+suche|suche|finde)\s+(?:der|die|das|den|dem|ein|eine|einen|mein|meine|meinen|meinem)?\s*(.+?)\s*[?!.]?\s*$"#
        ]

        for pattern in patterns {
            guard let match = firstMatch(pattern: pattern, in: text), match.count == 1 else {
                continue
            }

            let query = cleanedItemName(match[0])
            if !query.isEmpty {
                return .findItem(query: query, originalText: text, aliases: [])
            }
        }

        return nil
    }

    private func firstMatch(pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }

        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else {
            return nil
        }

        return (1..<match.numberOfRanges).compactMap { index in
            guard let swiftRange = Range(match.range(at: index), in: text) else {
                return nil
            }
            return String(text[swiftRange]).trimmedForStorage
        }
    }

    private func cleanedItemName(_ text: String) -> String {
        removeLeadingArticles(text)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmedForStorage
    }

    private func cleanedLocation(_ text: String) -> String {
        text
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: ".!? "))
    }

    private func removeLeadingArticles(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"^(?:der|die|das|den|dem|ein|eine|einen|einem|mein|meine|meinen|meinem)\s+"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )
    }

    func detectedLanguage(for text: String) -> NLLanguage? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        return recognizer.dominantLanguage
    }
}
