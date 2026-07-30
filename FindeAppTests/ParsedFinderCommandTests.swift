import XCTest
@testable import FindeApp

final class ParsedFinderCommandTests: XCTestCase {
    func testStoreCommandConvertsToFinderIntentWithAliases() throws {
        let json = """
        {
          "intent": "storeItem",
          "itemName": "Gürtellochpresse",
          "location": "Gartenhaus an der Werkzeugwand",
          "aliases": ["Presse", "Werkzeug fuer Lederloecher", "Presse"],
          "confidence": 0.91
        }
        """

        let command = try JSONDecoder().decode(ParsedFinderCommand.self, from: Data(json.utf8))
        let intent = command.finderIntent(originalText: "Merke dir die Gürtellochpresse")

        XCTAssertEqual(
            intent,
            .storeItem(
                itemName: "Gürtellochpresse",
                location: "Gartenhaus an der Werkzeugwand",
                originalText: "Merke dir die Gürtellochpresse",
                aliases: ["Presse", "Werkzeug fuer Lederloecher"]
            )
        )
    }

    func testFindCommandConvertsToFinderIntentWithAliases() throws {
        let json = """
        {
          "intent": "findItem",
          "query": "Presse",
          "aliases": ["Werkzeug fuer Guertelloecher"],
          "confidence": 0.83
        }
        """

        let command = try JSONDecoder().decode(ParsedFinderCommand.self, from: Data(json.utf8))
        let intent = command.finderIntent(originalText: "Wo ist das Werkzeug fuer Guertelloecher?")

        XCTAssertEqual(
            intent,
            .findItem(
                query: "Presse",
                originalText: "Wo ist das Werkzeug fuer Guertelloecher?",
                aliases: ["Werkzeug fuer Guertelloecher"]
            )
        )
    }

    func testLowConfidenceFallsBackToParser() {
        let command = ParsedFinderCommand(
            intent: .storeItem,
            itemName: "Presse",
            location: "Gartenhaus",
            query: nil,
            aliases: nil,
            confidence: 0.42,
            reason: "Zu unsicher"
        )

        XCTAssertNil(command.finderIntent(originalText: "unklar"))
    }
}
