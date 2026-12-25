//
//  marubatsuUITests.swift
//  marubatsuUITests
//
//  主要な流れの確認とストア用の撮影（結果バンドルの添付に残る）。
//

import XCTest

@MainActor
final class marubatsuUITests: XCTestCase {

    override func setUp() { continueAfterFailure = false }

    private func launch(_ extra: [String] = [], lang: String = "ja") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-noads", "-AppleLanguages", "(\(lang))",
                               "-AppleLocale", lang == "ja" ? "ja_JP" : "en_US"] + extra
        app.launch()
        return app
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func waitForTurn(_ app: XCUIApplication, _ turn: String) {
        let p = NSPredicate(format: "label BEGINSWITH %@", turn)
        expectation(for: p, evaluatedWith: app.staticTexts["status"])
        waitForExpectations(timeout: 90)
    }

    private func walk(_ lang: String) {
        let turn = lang == "ja" ? "あなたの番" : "Your turn"
        var app = launch(lang: lang)
        // 体験問題を全問解くと、そのまま塔へ入る。
        for (k, answer) in [3, 4, 12, 9].enumerated() {
            let cell = app.buttons["cell\(answer)"]
            XCTAssertTrue(cell.waitForExistence(timeout: 90))
            cell.tap()
            let next = app.buttons["next"]
            expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: next)
            waitForExpectations(timeout: 90)
            if k == 2 { sleep(1); shot("\(lang)-1-lines") }
            next.tap()
        }
        waitForTurn(app, turn)
        app.buttons["cell5"].tap()
        waitForTurn(app, turn)
        app.terminate()

        app = launch(["-skiptutorial", "-floor", "4"], lang: lang)
        XCTAssertTrue(app.buttons["tower"].waitForExistence(timeout: 90))
        shot("\(lang)-3-tower")
        app.buttons["tower"].tap()
        waitForTurn(app, turn)
        shot("\(lang)-2-board")
        app.terminate()

        app = launch(["-skiptutorial"], lang: lang)
        XCTAssertTrue(app.buttons["daily"].waitForExistence(timeout: 90))
        app.buttons["daily"].tap()
        waitForTurn(app, turn)
        shot("\(lang)-4-daily")
        // 打てるマスを順に打って決着まで。
        let open = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cell' AND isEnabled == true"))
        let limit = Date().addingTimeInterval(400)
        while Date() < limit, !app.staticTexts["result"].exists {
            if open.firstMatch.waitForExistence(timeout: 2) { open.firstMatch.tap() }
        }
        XCTAssertTrue(app.staticTexts["result"].waitForExistence(timeout: 90))
        shot("\(lang)-5-result")
        app.buttons["primary"].tap()
        waitForTurn(app, turn)
    }

    func testJapanese() { walk("ja") }
    func testEnglish() { walk("en") }

    func testLargestBoardFits() {
        let app = launch(["-skiptutorial", "-floor", "6"])
        XCTAssertTrue(app.buttons["tower"].waitForExistence(timeout: 90))
        app.buttons["tower"].tap()
        let last = app.buttons["cell99"]
        XCTAssertTrue(last.waitForExistence(timeout: 90))
        XCTAssertTrue(app.windows.firstMatch.frame.contains(last.frame))
        shot("ja-6-max")
    }
}
