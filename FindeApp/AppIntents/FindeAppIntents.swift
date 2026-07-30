import AppIntents
import Foundation

struct RememberFindeItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Ort in Finde merken"
    static var description = IntentDescription("Speichert, wo ein Gegenstand liegt.")
    static var openAppWhenRun = false

    @Parameter(title: "Gegenstand", requestValueDialog: "Was soll ich mir merken?")
    var itemName: String

    @Parameter(title: "Ort", requestValueDialog: "Wo liegt der Gegenstand?")
    var location: String

    static var parameterSummary: some ParameterSummary {
        Summary("Merke \(\.$itemName) liegt \(\.$location)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let answer = try await FindeIntentStore().remember(itemName: itemName, location: location)
        return .result(dialog: IntentDialog(stringLiteral: answer))
    }
}

struct FindFindeItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Gegenstand mit Finde suchen"
    static var description = IntentDescription("Sucht den gespeicherten Ort eines Gegenstands.")
    static var openAppWhenRun = false

    @Parameter(title: "Gegenstand", requestValueDialog: "Was soll ich suchen?")
    var query: String

    static var parameterSummary: some ParameterSummary {
        Summary("Suche \(\.$query)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let answer = try await FindeIntentStore().find(item: query)
        return .result(dialog: IntentDialog(stringLiteral: answer))
    }
}

struct FindeAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RememberFindeItemIntent(),
            phrases: [
                "Merke einen Ort mit \(.applicationName)",
                "Speichere etwas in \(.applicationName)"
            ],
            shortTitle: "Ort merken",
            systemImageName: "tray.and.arrow.down"
        )

        AppShortcut(
            intent: FindFindeItemIntent(),
            phrases: [
                "Suche etwas mit \(.applicationName)",
                "Finde einen Gegenstand mit \(.applicationName)"
            ],
            shortTitle: "Gegenstand suchen",
            systemImageName: "magnifyingglass"
        )
    }
}
