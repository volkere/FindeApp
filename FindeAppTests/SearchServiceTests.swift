import XCTest
@testable import FindeApp

final class SearchServiceTests: XCTestCase {
    private let searchService = SearchService()

    func testFindsCompoundWordByPartialQuery() {
        let item = StoredItem(
            name: "Gürtellochpresse",
            locationText: "in das Gartenhaus an der Werkzeugwand",
            contextText: "Ich habe die Gürtellochpresse in das Gartenhaus an der Werkzeugwand abgelegt"
        )

        let result = searchService.bestMatch(for: "Presse", in: [item])

        XCTAssertEqual(result?.item.name, "Gürtellochpresse")
        XCTAssertEqual(searchService.answer(for: result), "Gürtellochpresse liegt in das Gartenhaus an der Werkzeugwand.")
    }

    func testRanksExactNameAboveLocationMatch() {
        let exactItem = StoredItem(
            name: "Akkuschrauber",
            locationText: "im Kellerregal",
            contextText: "Der Akkuschrauber liegt im Kellerregal"
        )
        let locationOnlyItem = StoredItem(
            name: "Bohrer",
            locationText: "neben dem Akkuschrauber-Koffer",
            contextText: "Der Bohrer liegt neben dem Akkuschrauber-Koffer"
        )

        let results = searchService.rankedMatches(for: "Akkuschrauber", in: [locationOnlyItem, exactItem])

        XCTAssertEqual(results.first?.item.name, "Akkuschrauber")
    }

    func testReturnsNilForUnknownItem() {
        let item = StoredItem(
            name: "Hammer",
            locationText: "in der Werkbank",
            contextText: "Der Hammer liegt in der Werkbank"
        )

        let result = searchService.bestMatch(for: "Reisepass", in: [item])

        XCTAssertNil(result)
    }

    func testFindsItemBySemanticAlias() {
        let item = StoredItem(
            name: "Gürtellochpresse",
            locationText: "im Gartenhaus",
            contextText: "Die Gürtellochpresse liegt im Gartenhaus",
            aliases: ["Werkzeug fuer Lederloecher"]
        )

        let result = searchService.rankedMatches(
            for: "Lochwerkzeug",
            aliases: ["Werkzeug fuer Lederloecher"],
            in: [item]
        ).first

        XCTAssertEqual(result?.item.name, "Gürtellochpresse")
    }
}
