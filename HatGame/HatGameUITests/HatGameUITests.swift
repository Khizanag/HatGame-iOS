//
//  HatGameUITests.swift
//  HatGameUITests
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import XCTest

/// Single-device game flows, driven through accessibility identifiers. The
/// DEBUG `-uiTestScreen game` hook opens a started two-team, two-word game.
final class HatGameUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHowToPlayOpensTheRulesPageFromTheToolbar() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestResetState"]
        app.launch()

        let howToPlay = app.buttons["home.howToPlay"]
        XCTAssertTrue(howToPlay.waitForExistence(timeout: 10))
        howToPlay.tap()

        XCTAssertTrue(app.staticTexts["Three rounds, the same words"].waitForExistence(timeout: 5))
        let question = app.buttons["Who explains?"]
        for _ in 0 ..< 8 where !(question.exists && question.isHittable) { app.swipeUp() }
        question.tap()
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'On a team’s first turn'")).firstMatch
                .waitForExistence(timeout: 5),
            "the question didn't open to its answer"
        )
    }

    @MainActor
    func testAGameEndedWithPointsIsKeptInHistory() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTestScreen", "game", "-uiTestResetState", "-uiTestDisableAnimations", "-uiTestHistory", "empty",
        ]
        app.launch()
        startRound(in: app)
        tapWhenEnabled(app.buttons["nextTeam.play"])
        let gotIt = app.buttons["game.gotIt"]
        XCTAssertTrue(gotIt.waitForExistence(timeout: 5))
        gotIt.tap()
        gotIt.tap()
        XCTAssertTrue(app.staticTexts["turnResults.title"].waitForExistence(timeout: 5))
        app.buttons["game.endGame"].tap()
        let confirm = app.buttons["game.endGame.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        let history = app.buttons["home.history"]
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        history.tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Alpha led'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the ended game isn't in History")
        row.tap()

        XCTAssertTrue(app.staticTexts["Standings"].waitForExistence(timeout: 5))
        let turns = app.staticTexts["Turn by Turn"]
        for _ in 0 ..< 6 where !turns.exists { app.swipeUp() }
        XCTAssertTrue(turns.exists, "the recap has no turns")
    }

    @MainActor
    func testDeletingAGameFromItsRecapLeavesHistory() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "recap", "-uiTestResetState", "-uiTestDisableAnimations"]
        app.launch()

        let delete = app.buttons["recap.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 10))
        delete.tap()
        let confirm = app.buttons["history.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        let remaining = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mimes won'")).firstMatch
        XCTAssertTrue(remaining.waitForExistence(timeout: 5), "deleting didn't return to History")
        let deleted = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Night Owls won'")).firstMatch
        XCTAssertFalse(deleted.exists, "the deleted game is still listed")
    }

    @MainActor
    func testEmptyHistoryOffersToStartAGame() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "history", "-uiTestHistory", "empty", "-uiTestResetState"]
        app.launch()

        XCTAssertTrue(app.staticTexts["No games yet"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Start a Game"].exists)
    }

    @MainActor
    func testEmptyingTheHatAdvancesToRoundTwo() throws {
        let app = launchIntoTestGame()
        startRound(in: app)
        let roundTitle = app.staticTexts["nextTeam.roundTitle"]
        XCTAssertTrue(roundTitle.waitForExistence(timeout: 10))
        let roundOneTitle = roundTitle.label

        tapWhenEnabled(app.buttons["nextTeam.play"])
        let gotIt = app.buttons["game.gotIt"]
        XCTAssertTrue(gotIt.waitForExistence(timeout: 5))
        gotIt.tap()
        gotIt.tap()

        XCTAssertTrue(app.staticTexts["turnResults.title"].waitForExistence(timeout: 5))
        app.buttons["turnResults.continue"].tap()

        // Round two opens on its intro before the next turn.
        startRound(in: app)
        XCTAssertTrue(roundTitle.waitForExistence(timeout: 5))
        XCTAssertNotEqual(roundTitle.label, roundOneTitle)
        XCTAssertTrue(roundTitle.label.contains("2"), "Expected round two, got \(roundTitle.label)")
    }

    @MainActor
    func testTheFinalResultsRevealTheWinnerOnAPodium() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "results", "-uiTestResetState"]
        app.launch()

        XCTAssertTrue(app.descendants(matching: .any)["results.podium"].waitForExistence(timeout: 10))
        let playAgain = app.buttons["results.playAgain"]
        XCTAssertTrue(playAgain.waitForExistence(timeout: 5))
        // The actions arm only once the winner is revealed.
        tapWhenEnabled(playAgain)
        XCTAssertTrue(app.buttons["randomization.randomize"].waitForExistence(timeout: 10), "Play Again didn't rematch")
    }

    @MainActor
    func testFillTheHatTypesWordsByDefaultAndCanPickThem() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "fillHat", "-uiTestResetState", "-uiTestDisableAnimations"]
        app.launch()

        let manual = app.buttons["wordSource.manual"]
        let automatic = app.buttons["wordSource.automatic"]
        let next = app.buttons["wordSource.continue"]
        XCTAssertTrue(manual.waitForExistence(timeout: 10), "manual tile missing")
        XCTAssertTrue(manual.isSelected, "manual not selected")
        XCTAssertFalse(automatic.isSelected)
        XCTAssertEqual(next.label, "Write Words")

        automatic.tap()
        XCTAssertTrue(automatic.isSelected, "automatic not selected")
        XCTAssertFalse(manual.isSelected)
        XCTAssertEqual(next.label, "Draw Words")

        next.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["wordGeneration.status"].waitForExistence(timeout: 5),
            "word generation didn't open"
        )
    }

    @MainActor
    func testFillTheHatWriteWordsOpensWordInput() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "fillHat", "-uiTestResetState", "-uiTestDisableAnimations"]
        app.launch()

        let next = app.buttons["wordSource.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        next.tap()

        XCTAssertTrue(app.textFields["wordInput.wordField"].waitForExistence(timeout: 5))
    }

    /// Runs with animations on: the roulette and the shuffle play out in full.
    @MainActor
    func testRouletteRevealsAStartingTeamAndTheShuffleStartsTheGame() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "randomization", "-uiTestResetState"]
        app.launch()

        let randomize = app.buttons["randomization.randomize"]
        XCTAssertTrue(randomize.waitForExistence(timeout: 10))
        randomize.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["randomization.revealedTeam"].waitForExistence(timeout: 8),
            "no team revealed"
        )

        app.buttons["randomization.start"].tap()
        XCTAssertTrue(app.buttons["roundIntro.start"].waitForExistence(timeout: 10), "the game didn't start")
        startRound(in: app)

        // With animations on, the countdown runs before the turn's clock.
        tapWhenEnabled(app.buttons["nextTeam.play"])
        XCTAssertTrue(app.descendants(matching: .any)["countdown"].waitForExistence(timeout: 5), "no countdown")
        XCTAssertTrue(app.buttons["game.gotIt"].waitForExistence(timeout: 8), "the turn didn't start")
    }

    @MainActor
    func testSwipeBackIsDisabledInsideTheGameLoop() throws {
        let app = launchIntoTestGame()
        let play = app.buttons["roundIntro.start"]
        XCTAssertTrue(play.waitForExistence(timeout: 10))

        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        edge.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))

        XCTAssertTrue(play.waitForExistence(timeout: 2))
        XCTAssertTrue(play.isHittable)
        XCTAssertFalse(app.navigationBars.buttons["BackButton"].exists)
    }

    @MainActor
    func testKilledGameIsOfferedForResumeAndComesBackPaused() throws {
        let app = launchIntoTestGame()
        startRound(in: app)
        tapWhenEnabled(app.buttons["nextTeam.play"])
        let gotIt = app.buttons["game.gotIt"]
        XCTAssertTrue(gotIt.waitForExistence(timeout: 5))
        gotIt.tap()
        // Saves are asynchronous; give the write a moment before killing the app.
        Thread.sleep(forTimeInterval: 1)
        app.terminate()

        let relaunched = XCUIApplication()
        relaunched.launch()
        let resume = relaunched.buttons["home.resumeButton"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        resume.tap()

        XCTAssertTrue(relaunched.buttons["game.pause"].waitForExistence(timeout: 5))
        XCTAssertTrue(
            relaunched.otherElements["game.pausedOverlay"].waitForExistence(timeout: 5)
                || relaunched.descendants(matching: .any)["game.pausedOverlay"].exists,
            "A restored turn should come back paused"
        )
        // While paused, the turn's controls sit disabled behind the modal overlay.
        let restoredGotIt = relaunched.buttons["game.gotIt"]
        XCTAssertFalse(restoredGotIt.exists && restoredGotIt.isEnabled)

        relaunched.terminate()
        launchClearingSavedGame().terminate()
    }

    @MainActor
    func testAPausedWordIsChangedByItsAuthor() throws {
        let app = launchIntoTestGame()
        startRound(in: app)
        tapWhenEnabled(app.buttons["nextTeam.play"])
        XCTAssertTrue(app.buttons["game.gotIt"].waitForExistence(timeout: 5))
        app.buttons["game.pause"].tap()

        tapWhenEnabled(app.buttons["game.paused.changeWord"])
        XCTAssertTrue(app.descendants(matching: .any)["fixWord.author"].waitForExistence(timeout: 5))
        tapWhenEnabled(app.buttons["fixWord.agree"])
        // Ben and Cat wrote the words and Ann explains, so the phone goes to the author.
        tapWhenEnabled(app.buttons["fixWord.ready"])

        let field = app.textFields["fixWord.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        replaceText(in: field, with: "river\n")
        XCTAssertTrue(
            app.descendants(matching: .any)["fixWord.problem"].waitForExistence(timeout: 5),
            "a word already in the hat, or the same word, should be refused"
        )
        field.tap()
        replaceText(in: field, with: "Lantern")
        app.navigationBars.buttons["Save"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["game.paused.changeNote"].waitForExistence(timeout: 5))
        app.buttons["game.pause"].tap()
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Lantern'")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5), "the card should show the changed word")
    }

    @MainActor
    func testEndGameLeavesTheLoopAndClearsTheSave() throws {
        let app = launchIntoTestGame()
        let endGame = app.buttons["game.endGame"]
        XCTAssertTrue(endGame.waitForExistence(timeout: 10))
        endGame.tap()

        // The dialog may expose its buttons twice (popover and sheet forms).
        let confirm = app.buttons["game.endGame.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.buttons["roundIntro.start"].waitForNonExistence(timeout: 5))
        app.terminate()

        let relaunched = XCUIApplication()
        relaunched.launch()
        XCTAssertFalse(relaunched.buttons["home.resumeButton"].waitForExistence(timeout: 3))
        relaunched.terminate()
    }

    @MainActor
    func testSaveAndExitKeepsTheGameForResume() throws {
        let app = launchIntoTestGame()
        let endGame = app.buttons["game.endGame"]
        XCTAssertTrue(endGame.waitForExistence(timeout: 10))
        endGame.tap()

        let saveAndExit = app.buttons["game.endGame.saveAndExit"].firstMatch
        XCTAssertTrue(saveAndExit.waitForExistence(timeout: 5))
        saveAndExit.tap()

        XCTAssertTrue(app.buttons["home.resumeButton"].waitForExistence(timeout: 5))
        app.terminate()
        launchClearingSavedGame().terminate()
    }
}

// MARK: - Helpers
private extension HatGameUITests {
    @MainActor
    func launchIntoTestGame() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestScreen", "game", "-uiTestResetState", "-uiTestDisableAnimations"]
        app.launch()
        return app
    }

    /// Reads past a round's intro, which opens every round before its first turn.
    @MainActor
    func startRound(in app: XCUIApplication) {
        tapWhenEnabled(app.buttons["roundIntro.start"])
    }

    /// Empties a focused field and types `text` into it.
    @MainActor
    func replaceText(in field: XCUIElement, with text: String) {
        let length = (field.value as? String)?.count ?? 0
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: length + 2) + text)
    }

    /// Waits for `button` to exist and become enabled, then taps it. Next
    /// Team's Play arms itself a moment after the screen appears.
    @MainActor
    func tapWhenEnabled(_ button: XCUIElement, timeout: TimeInterval = 10) {
        XCTAssertTrue(button.waitForExistence(timeout: timeout))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: button)
        XCTAssertEqual(XCTWaiter().wait(for: [enabled], timeout: timeout), .completed)
        button.tap()
    }

    @MainActor
    func launchClearingSavedGame() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestResetState"]
        app.launch()
        XCTAssertTrue(app.buttons["home.resumeButton"].waitForNonExistence(timeout: 5))
        return app
    }
}
