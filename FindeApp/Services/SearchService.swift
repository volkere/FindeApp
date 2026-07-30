import Foundation

struct SearchResult: Identifiable {
    var id: UUID { item.id }
    let item: StoredItem
    let score: Double
    let matchedText: String
}

enum TextNormalizer {
    static let stopWords: Set<String> = [
        "der", "die", "das", "den", "dem", "ein", "eine", "einen", "einem",
        "mein", "meine", "meinen", "meinem", "wo", "ist", "sind", "liegt",
        "liegen", "steht", "stehen", "ich", "habe", "hab", "suche", "finde"
    ]

    static func normalizedSearchText(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "de-DE"))
            .lowercased()
            .replacingOccurrences(of: #"[^a-z0-9äöüß\s]"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmedForStorage
    }

    static func tokens(from text: String) -> [String] {
        normalizedSearchText(text)
            .split(separator: " ")
            .map(String.init)
            .filter { !stopWords.contains($0) }
    }
}

struct SearchService {
    func rankedMatches(for query: String, in items: [StoredItem]) -> [SearchResult] {
        let normalizedQuery = TextNormalizer.normalizedSearchText(query)
        let queryTokens = TextNormalizer.tokens(from: query)

        guard !normalizedQuery.isEmpty else {
            return []
        }

        return items.compactMap { item in
            let candidateTexts = searchableTexts(for: item)
            let best = candidateTexts
                .map { candidate in
                    score(query: normalizedQuery, queryTokens: queryTokens, candidate: candidate)
                }
                .max { $0.score < $1.score }

            guard let best, best.score >= 0.45 else {
                return nil
            }

            return SearchResult(item: item, score: best.score, matchedText: best.text)
        }
        .sorted {
            if $0.score == $1.score {
                return $0.item.updatedAt > $1.item.updatedAt
            }
            return $0.score > $1.score
        }
    }

    func rankedMatches(for query: String, aliases: [String], in items: [StoredItem]) -> [SearchResult] {
        let terms = ([query] + aliases)
            .map(\.trimmedForStorage)
            .filter { !$0.isEmpty }
            .uniquedPreservingOrder()

        var bestByItemID: [UUID: SearchResult] = [:]

        for term in terms {
            for result in rankedMatches(for: term, in: items) {
                if let existing = bestByItemID[result.item.id], existing.score >= result.score {
                    continue
                }
                bestByItemID[result.item.id] = result
            }
        }

        return bestByItemID.values.sorted {
            if $0.score == $1.score {
                return $0.item.updatedAt > $1.item.updatedAt
            }
            return $0.score > $1.score
        }
    }

    func bestMatch(for query: String, in items: [StoredItem]) -> SearchResult? {
        rankedMatches(for: query, in: items).first
    }

    func answer(for result: SearchResult?) -> String {
        guard let result else {
            return "Ich habe dazu noch keinen gespeicherten Ort gefunden."
        }

        return "\(result.item.name) liegt \(result.item.locationText)."
    }

    private func searchableTexts(for item: StoredItem) -> [String] {
        var texts = [
            item.name,
            item.normalizedName,
            item.locationText,
            item.contextText
        ]
        texts.append(contentsOf: item.aliases)
        return texts.map(TextNormalizer.normalizedSearchText)
    }

    private func score(
        query: String,
        queryTokens: [String],
        candidate: String
    ) -> (score: Double, text: String) {
        guard !candidate.isEmpty else {
            return (0, candidate)
        }

        if query == candidate {
            return (1, candidate)
        }

        if candidate.contains(query) {
            return (0.92, candidate)
        }

        if query.contains(candidate), candidate.count > 3 {
            return (0.82, candidate)
        }

        let candidateTokens = Set(TextNormalizer.tokens(from: candidate))
        if !queryTokens.isEmpty {
            let exactTokenMatches = queryTokens.filter(candidateTokens.contains).count
            if exactTokenMatches > 0 {
                return (0.72 + (Double(exactTokenMatches) / Double(queryTokens.count)) * 0.15, candidate)
            }

            let partialTokenMatches = queryTokens.filter { queryToken in
                candidateTokens.contains { candidateToken in
                    candidateToken.contains(queryToken) || queryToken.contains(candidateToken)
                }
            }.count

            if partialTokenMatches > 0 {
                return (0.62 + (Double(partialTokenMatches) / Double(queryTokens.count)) * 0.15, candidate)
            }
        }

        let distance = levenshteinDistance(query, candidate)
        let maxLength = max(query.count, candidate.count)
        guard maxLength > 0 else {
            return (0, candidate)
        }

        let similarity = 1 - (Double(distance) / Double(maxLength))
        return (similarity >= 0.68 ? similarity : 0, candidate)
    }

    private func levenshteinDistance(_ lhs: String, _ rhs: String) -> Int {
        let left = Array(lhs)
        let right = Array(rhs)

        if left.isEmpty { return right.count }
        if right.isEmpty { return left.count }

        var previous = Array(0...right.count)
        var current = Array(repeating: 0, count: right.count + 1)

        for leftIndex in 1...left.count {
            current[0] = leftIndex

            for rightIndex in 1...right.count {
                let substitutionCost = left[leftIndex - 1] == right[rightIndex - 1] ? 0 : 1
                current[rightIndex] = min(
                    previous[rightIndex] + 1,
                    current[rightIndex - 1] + 1,
                    previous[rightIndex - 1] + substitutionCost
                )
            }

            swap(&previous, &current)
        }

        return previous[right.count]
    }
}
