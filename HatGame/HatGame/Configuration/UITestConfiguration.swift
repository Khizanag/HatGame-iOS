//
//  UITestConfiguration.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 08.06.26.
//

import Navigation
import SwiftUI

// MARK: - UI test deep linking
extension View {
    /// Deep-links the app to the screen named by the `-uiTestScreen` launch
    /// argument so the snapshot harness can land on any screen directly.
    /// A no-op in release builds and whenever the argument is absent.
    func uiTestDeepLink(_ navigator: Navigator) -> some View {
        #if DEBUG
        return task {
            try? await Task.sleep(for: .milliseconds(120))
            await UITestConfiguration.prepareHistory()
            UITestConfiguration.deepLink(using: navigator)
        }
        #else
        return self
        #endif
    }
}

#if DEBUG
// MARK: - UI test configuration
/// Reads the launch arguments the snapshot harness passes through `simctl`.
/// Compiled only into DEBUG builds — never shipped.
enum UITestConfiguration {
    static var screen: String? {
        value(for: "-uiTestScreen")
    }

    static var colorScheme: AppColorScheme? {
        value(for: "-uiTestColorScheme").flatMap(AppColorScheme.init(rawValue:))
    }

    /// `-uiTestHistory empty` starts with no games; `samples` with the sample games.
    static var history: String? {
        value(for: "-uiTestHistory")
    }

    static var disablesAnimations: Bool {
        CommandLine.arguments.contains("-uiTestDisableAnimations")
    }

    private static var hasResetSavedGame = false

    /// True once per launch when `-uiTestResetState` asks to start without a
    /// saved game; the relaunch half of a restore test omits the flag.
    @MainActor
    static func consumeSavedGameReset() -> Bool {
        guard CommandLine.arguments.contains("-uiTestResetState"), !hasResetSavedGame else { return false }
        hasResetSavedGame = true
        return true
    }

    @MainActor
    static func deepLink(using navigator: Navigator) {
        guard navigator.navigationPath.isEmpty else { return }
        switch screen {
        case "settings":
            navigator.push(.settings)
        case "rules":
            navigator.push(.rules)
        case "history":
            navigator.push(.history)
        case "recap":
            navigator.push(.history)
            navigator.push(.gameRecap(GameRecord.samples()[0].id))
        case "defaults":
            navigator.push(.defaultsSettings)
        case "appIcon":
            navigator.push(.appIconSelection)
        case "developer":
            navigator.push(.developerInfo)
        case "game":
            navigator.present(.uiTestGame)
        case "fillHat":
            navigator.present(.uiTestFillHat)
        case "randomization":
            navigator.present(.uiTestRandomization)
        case "turnResults":
            navigator.present(.uiTestTurnResults)
        case "results":
            navigator.present(.uiTestResults)
        default:
            break
        }
    }

    private static func value(for flag: String) -> String? {
        let arguments = CommandLine.arguments
        guard
            let index = arguments.firstIndex(of: flag),
            index + 1 < arguments.count
        else {
            return nil
        }
        return arguments[index + 1]
    }
}
// MARK: - UI test game
extension GameConfiguration {
    /// Two teams of two and a two-word hat: the shortest game that still
    /// exercises turns, rotation, and every round. Ben and Cat wrote the
    /// words, so changing one passes the phone away from Ann, who explains first.
    static var uiTestGame: GameConfiguration {
        let alphaId = UUID()
        let betaId = UUID()
        let ben = Player(name: "Ben", teamId: alphaId)
        let cat = Player(name: "Cat", teamId: betaId)
        return GameConfiguration(
            wordsPerPlayer: 1,
            roundDuration: 60,
            isSkippingEnabled: true,
            teams: [
                Team(
                    id: alphaId,
                    name: "Alpha",
                    players: [Player(name: "Ann", teamId: alphaId), ben],
                    color: TeamDefaultColorGenerator.defaultColors[0]
                ),
                Team(
                    id: betaId,
                    name: "Beta",
                    players: [cat, Player(name: "Dan", teamId: betaId)],
                    color: TeamDefaultColorGenerator.defaultColors[1]
                ),
            ],
            words: [Word(text: "apple", authorId: cat.id), Word(text: "river", authorId: ben.id)]
        )
    }
}

// MARK: - UI test pages
extension Page {
    static var uiTestGame: Page<GameFlowView> {
        Page<GameFlowView>(id: "uiTestGame") {
            GameFlowView(launch: .uiTestGame)
        }
    }

    static var uiTestRandomization: Page<GameFlowView> {
        Page<GameFlowView>(id: "uiTestRandomization") {
            GameFlowView(launch: .uiTestRandomization)
        }
    }

    static var uiTestFillHat: Page<GameFlowView> {
        Page<GameFlowView>(id: "uiTestFillHat") {
            GameFlowView(launch: .uiTestFillHat)
        }
    }

    static var uiTestTurnResults: Page<GameFlowView> {
        Page<GameFlowView>(id: "uiTestTurnResults") {
            GameFlowView(launch: .uiTestTurnResults)
        }
    }

    static var uiTestResults: Page<GameFlowView> {
        Page<GameFlowView>(id: "uiTestResults") {
            GameFlowView(launch: .uiTestResults)
        }
    }
}

// MARK: - UI test randomness
/// A fixed-seed generator, so a played test game draws its words in the same
/// order on every run and its snapshots compare.
struct UITestGenerator: RandomNumberGenerator {
    private var state: UInt64 = 0x9E37_79B9_7F4A_7C15

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

// MARK: - UI test play
extension GameEngine {
    /// Plays one turn that guesses every word it draws, leaving the game on
    /// that turn's results.
    func playUITestTurn() {
        beginTurn()
        for _ in state.words where phase == .playing {
            guess()
        }
    }

    /// Plays every turn, each guessing every word, until the game is over.
    func playUITestGame() {
        for _ in 0..<(GameRound.allCases.count * 4) where phase != .finished {
            if phase == .turnResults {
                continueAfterTurn()
            } else {
                playUITestTurn()
            }
        }
    }
}
#endif
