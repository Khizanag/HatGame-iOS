//
//  AccessibilityAuditUITests.swift
//  HatGameUITests
//

import XCTest

/// Runs Apple's accessibility audit on every screen the DEBUG deep link can
/// open, at the default text size and the largest accessibility size
/// (constitution article 18). Each issue fails the test with its element.
final class AccessibilityAuditUITests: XCTestCase {
    /// `nil` is Home; the rest are `-uiTestScreen` values.
    private static let screens: [String?] = [
        nil, "rules", "history", "recap", "settings", "defaults", "appIcon", "developer", "fillHat",
        "randomization", "game", "turnResults", "results",
    ]

    private static let largestSize = "UICTContentSizeCategoryAccessibilityXXXL"

    /// Issues already recorded as open in CONSTITUTION.md ("Not yet
    /// conforming"), by screen and kind. They're expected until fixed; any
    /// other issue fails, so the audit only ratchets toward passing.
    private static let knownOpen: [String: Set<String>] = [
        "contrast": ["home", "fillHat", "appIcon", "randomization", "developer", "paused"],
        "dynamicType": ["defaults", "developer", "appIcon", "paused"],
        "textClipped": ["settings", "defaults", "paused"],
        "inaccessibleText": ["fillHat", "defaults"],
    ]

    private static func isKnownOpen(screen: String, issue: XCUIAccessibilityAuditIssue) -> Bool {
        let kind: String
        switch issue.auditType {
        case .contrast: kind = "contrast"
        case .dynamicType: kind = "dynamicType"
        case .textClipped: kind = "textClipped"
        default:
            kind = issue.compactDescription.localizedCaseInsensitiveContains("inaccessible text")
                ? "inaccessibleText"
                : "other"
        }
        return knownOpen[kind]?.contains(screen) ?? false
    }

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    @MainActor
    func testEveryScreenPassesTheAuditAtTheDefaultSize() throws {
        try auditEveryScreen(contentSize: nil)
    }

    @MainActor
    func testEveryScreenPassesTheAuditAtTheLargestTextSize() throws {
        try auditEveryScreen(contentSize: Self.largestSize)
    }

    /// Changing a word is a sheet over a paused turn, reached only by
    /// playing, so it is walked step by step rather than deep-linked.
    @MainActor
    func testChangingAWordPassesTheAudit() throws {
        for contentSize in [nil, Self.largestSize] {
            let app = launch(screen: "game", contentSize: contentSize)
            tapWhenReady(app.buttons["roundIntro.start"])
            tapWhenReady(app.buttons["nextTeam.play"])
            tapWhenReady(app.buttons["game.pause"])
            XCTAssertTrue(app.buttons["game.paused.changeWord"].waitForExistence(timeout: 5))
            try audit(app, screen: "paused")

            tapWhenReady(app.buttons["game.paused.changeWord"])
            XCTAssertTrue(app.buttons["fixWord.agree"].waitForExistence(timeout: 5))
            sleep(1)
            try audit(app, screen: "fixWord.agree")

            tapWhenReady(app.buttons["fixWord.agree"])
            XCTAssertTrue(app.buttons["fixWord.ready"].waitForExistence(timeout: 5))
            sleep(1)
            try audit(app, screen: "fixWord.handOff")

            tapWhenReady(app.buttons["fixWord.ready"])
            XCTAssertTrue(app.textFields["fixWord.field"].waitForExistence(timeout: 5))
            // The step slides in, then the keyboard rises.
            sleep(2)
            try audit(app, screen: "fixWord.edit")
            app.terminate()
        }
    }
}

// MARK: - Audit
private extension AccessibilityAuditUITests {
    @MainActor
    func auditEveryScreen(contentSize: String?) throws {
        for screen in Self.screens {
            let app = launch(screen: screen, contentSize: contentSize)
            // Let deep links and entrance animations settle.
            sleep(2)
            // The finale reveals its winner before its actions arm; audit it settled.
            if screen == "results" {
                let armed = XCTNSPredicateExpectation(
                    predicate: NSPredicate(format: "isEnabled == true"),
                    object: app.buttons["results.playAgain"]
                )
                _ = XCTWaiter().wait(for: [armed], timeout: 8)
            }

            try audit(app, screen: screen ?? "home")
            app.terminate()
        }
    }

    @MainActor
    func launch(screen: String?, contentSize: String?) -> XCUIApplication {
        let app = XCUIApplication()
        // Confetti and looping glows are decoration; audit the screen they settle on.
        app.launchArguments = ["-uiTestResetState", "-uiTestDisableAnimations"]
        if let screen {
            app.launchArguments += ["-uiTestScreen", screen]
        }
        if let contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 5)
        return app
    }

    @MainActor
    func tapWhenReady(_ button: XCUIElement) {
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: button)
        _ = XCTWaiter().wait(for: [enabled], timeout: 10)
        button.tap()
    }

    /// Fails on every issue the audit finds on what `app` shows now, save
    /// the exemptions below and the issues recorded as open.
    @MainActor
    func audit(_ app: XCUIApplication, screen name: String) throws {
        let screenHeight = app.frame.height
        let navigationBars = app.navigationBars.allElementsBoundByIndex.map(\.frame)
        try app.performAccessibilityAudit { issue in
            // The action bar caps its buttons' text so it never buries the
            // screen: "bars stop growing" (constitution article 15). With
            // its two buttons at most, it reaches a quarter of the way up.
            if issue.auditType == .dynamicType, let element = issue.element,
               element.frame.minY > screenHeight * (element.elementType == .button ? 0.75 : 0.8) {
                return true
            }
            // The navigation bar's buttons are the system's: it caps their
            // text size and dims them while they're disabled.
            if issue.auditType == .dynamicType || issue.auditType == .contrast, let element = issue.element,
               element.elementType == .button,
               navigationBars.contains(where: { $0.contains(CGPoint(x: element.frame.midX, y: element.frame.midY)) }) {
                return true
            }
            // Content scrolled under the action bar is faded by the system's
            // soft scroll edge on purpose, and read once scrolled into view.
            if issue.auditType == .contrast, let element = issue.element,
               element.frame.minY > screenHeight * 0.8 {
                return true
            }
            // Apple reports these as within tolerance, not as failures.
            if issue.compactDescription.localizedCaseInsensitiveContains("nearly passed") {
                return true
            }
            let message = "[\(name)] \(issue.compactDescription) — "
                + "\(issue.element?.label ?? "no element")"
            if Self.isKnownOpen(screen: name, issue: issue) {
                XCTExpectFailure("Open under article 18; listed in CONSTITUTION.md", strict: false) {
                    XCTFail(message)
                }
            } else {
                XCTFail(message)
            }
            return true
        }
    }
}
