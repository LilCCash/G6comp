import XCTest

/// Flussi principali senza dipendere dalla rete: le schermate devono comparire anche con dati assenti.
final class NavigationUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication(); app.launch(); return app
    }

    func testAllTabsOpen() {
        let app = launch()
        for tab in ["Home", "Mappa", "Garage", "Personaggi", "Esplora"] {
            let b = app.tabBars.buttons[tab]
            XCTAssertTrue(b.waitForExistence(timeout: 20), "tab \(tab)")
            b.tap()
        }
    }

    func testDatabaseShowsSourcesAndKeyField() {
        let app = launch()
        let db = app.buttons["Database e fonti"]
        XCTAssertTrue(db.waitForExistence(timeout: 20))
        db.tap()
        let sources = app.buttons["Fonti e aggiornamenti"].firstMatch
        XCTAssertTrue(sources.waitForExistence(timeout: 10))
        sources.tap()
        XCTAssertTrue(app.secureTextFields.firstMatch.waitForExistence(timeout: 10), "campo chiave vice-city.app")
    }

    func testGlobalSearchOpens() {
        let app = launch()
        let search = app.buttons["Cerca"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 20))
        search.tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 10))
    }
}
