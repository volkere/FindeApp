import Foundation

enum ParsedFinderIntentKind: String, Codable {
    case storeItem
    case findItem
    case unknown
}

struct ParsedFinderCommand: Codable, Equatable {
    var intent: ParsedFinderIntentKind
    var itemName: String?
    var location: String?
    var query: String?
    var aliases: [String]?
    var confidence: Double
    var reason: String?

    func finderIntent(originalText: String, minimumConfidence: Double = 0.60) -> FinderIntent? {
        guard confidence >= minimumConfidence else {
            return nil
        }

        switch intent {
        case .storeItem:
            guard
                let itemName = itemName?.trimmedForStorage,
                let location = location?.trimmedForStorage,
                !itemName.isEmpty,
                !location.isEmpty
            else {
                return nil
            }

            return .storeItem(
                itemName: itemName,
                location: location,
                originalText: originalText,
                aliases: normalizedAliases(excluding: itemName)
            )

        case .findItem:
            guard let query = query?.trimmedForStorage, !query.isEmpty else {
                return nil
            }

            return .findItem(
                query: query,
                originalText: originalText,
                aliases: normalizedAliases(excluding: query)
            )

        case .unknown:
            return nil
        }
    }

    private func normalizedAliases(excluding itemName: String) -> [String] {
        let normalizedItemName = TextNormalizer.normalizedSearchText(itemName)

        return (aliases ?? [])
            .map(\.trimmedForStorage)
            .filter { !$0.isEmpty }
            .filter { TextNormalizer.normalizedSearchText($0) != normalizedItemName }
            .uniquedPreservingOrder()
    }
}

extension Array where Element == String {
    func uniquedPreservingOrder() -> [String] {
        var seen = Set<String>()
        var result: [String] = []

        for value in self {
            let key = TextNormalizer.normalizedSearchText(value)
            guard !key.isEmpty, !seen.contains(key) else {
                continue
            }

            seen.insert(key)
            result.append(value)
        }

        return result
    }
}
