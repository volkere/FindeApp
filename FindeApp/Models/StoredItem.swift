import Foundation
import SwiftData

@Model
final class StoredItem {
    @Attribute(.unique) var id: UUID
    var name: String
    var normalizedName: String
    var locationText: String
    var contextText: String
    var aliases: [String]
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        locationText: String,
        contextText: String,
        aliases: [String] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name.trimmedForStorage
        self.normalizedName = TextNormalizer.normalizedSearchText(name)
        self.locationText = locationText.trimmedForStorage
        self.contextText = contextText.trimmedForStorage
        self.aliases = aliases.map(\.trimmedForStorage).filter { !$0.isEmpty }
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    func updateLocation(_ location: String, context: String, aliases newAliases: [String] = []) {
        locationText = location.trimmedForStorage
        contextText = context.trimmedForStorage
        normalizedName = TextNormalizer.normalizedSearchText(name)
        aliases = (aliases + newAliases)
            .map(\.trimmedForStorage)
            .filter { !$0.isEmpty }
            .uniquedPreservingOrder()
        updatedAt = .now
    }
}

extension String {
    var trimmedForStorage: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
