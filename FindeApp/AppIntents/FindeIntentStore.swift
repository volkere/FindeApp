import Foundation
import SwiftData

@MainActor
struct FindeIntentStore {
    private let searchService = SearchService()

    func remember(itemName: String, location: String) throws -> String {
        let cleanName = itemName.trimmedForStorage
        let cleanLocation = location.trimmedForStorage

        guard !cleanName.isEmpty else {
            return "Ich habe keinen Gegenstand erkannt."
        }

        guard !cleanLocation.isEmpty else {
            return "Ich habe keinen Ort erkannt."
        }

        let context = try modelContext()
        let normalizedName = TextNormalizer.normalizedSearchText(cleanName)
        let descriptor = FetchDescriptor<StoredItem>(
            predicate: #Predicate { item in
                item.normalizedName == normalizedName
            }
        )

        if let existingItem = try context.fetch(descriptor).first {
            existingItem.updateLocation(cleanLocation, context: "\(cleanName) liegt \(cleanLocation)")
            try context.save()
            return "Alles klar. Ich habe aktualisiert: \(existingItem.name) liegt \(existingItem.locationText)."
        }

        let item = StoredItem(
            name: cleanName,
            locationText: cleanLocation,
            contextText: "\(cleanName) liegt \(cleanLocation)"
        )
        context.insert(item)
        try context.save()

        return "Alles klar. Ich merke mir: \(item.name) liegt \(item.locationText)."
    }

    func find(item query: String) throws -> String {
        let cleanQuery = query.trimmedForStorage

        guard !cleanQuery.isEmpty else {
            return "Ich habe keinen Suchbegriff erkannt."
        }

        let context = try modelContext()
        let descriptor = FetchDescriptor<StoredItem>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let items = try context.fetch(descriptor)
        let result = searchService.bestMatch(for: cleanQuery, in: items)

        return searchService.answer(for: result)
    }

    private func modelContext() throws -> ModelContext {
        let container = try ModelContainer(for: StoredItem.self)
        return container.mainContext
    }
}
