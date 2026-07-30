import XCTest
@testable import FindeApp

final class IntentParserTests: XCTestCase {
    private let parser = IntentParser()

    func testParsesStoreSentenceWithOriginalExample() {
        let intent = parser.parse("Ich habe die Gürtellochpresse in das Gartenhaus an der Werkzeugwand abgelegt")

        XCTAssertEqual(
            intent,
            .storeItem(
                itemName: "Gürtellochpresse",
                location: "in das Gartenhaus an der Werkzeugwand",
                originalText: "Ich habe die Gürtellochpresse in das Gartenhaus an der Werkzeugwand abgelegt",
                aliases: []
            )
        )
    }

    func testParsesShortLocationSentence() {
        let intent = parser.parse("Der Akkuschrauber liegt im Kellerregal.")

        XCTAssertEqual(
            intent,
            .storeItem(
                itemName: "Akkuschrauber",
                location: "im Kellerregal",
                originalText: "Der Akkuschrauber liegt im Kellerregal.",
                aliases: []
            )
        )
    }

    func testParsesStoreSentenceWithoutFinalVerb() {
        let intent = parser.parse("Ich habe die Presse im Gartenhaus an der Werkzeugwand")

        XCTAssertEqual(
            intent,
            .storeItem(
                itemName: "Presse",
                location: "im Gartenhaus an der Werkzeugwand",
                originalText: "Ich habe die Presse im Gartenhaus an der Werkzeugwand",
                aliases: []
            )
        )
    }

    func testParsesPresentTenseStoreSentence() {
        let intent = parser.parse("Ich lege die Presse ins Gartenhaus")

        XCTAssertEqual(
            intent,
            .storeItem(
                itemName: "Presse",
                location: "ins Gartenhaus",
                originalText: "Ich lege die Presse ins Gartenhaus",
                aliases: []
            )
        )
    }

    func testParsesFindQuestion() {
        let intent = parser.parse("Wo ist die Presse?")

        XCTAssertEqual(
            intent,
            .findItem(query: "Presse", originalText: "Wo ist die Presse?", aliases: [])
        )
    }

    func testParsesWhereDidIPutQuestion() {
        let intent = parser.parse("Wo habe ich den Akkuschrauber hingelegt?")

        XCTAssertEqual(
            intent,
            .findItem(query: "Akkuschrauber", originalText: "Wo habe ich den Akkuschrauber hingelegt?", aliases: [])
        )
    }
}
