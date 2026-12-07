//
//  GameLoopView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 16.11.26.
//

import DesignBook
import Navigation
import SwiftUI

/// The whole single-device game loop as one page: it moves through each
/// round's intro, Next Team, the get-ready countdown, the turn, Turn Results,
/// and Final Results as the engine's phase changes, instead of pushing pages
/// per turn. Back navigation is hidden (which also disables swipe-back), so
/// the loop can only move forward.
struct GameLoopView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(Navigator.self) private var navigator
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isEndGameConfirmationPresented = false
    @State private var hasEndedGame = false
    /// The last round whose intro was read this session.
    @State private var introducedRound: GameRound?
    /// A turn waiting on its countdown, with the explainer Next Team picked.
    @State private var pendingTurn: PendingTurn?

    var body: some View {
        phaseContent
            .navigationBarBackButtonHidden()
            .interactiveDismissDisabled()
            .toolbar { leavingToolbar }
            .confirmationDialog(
                localized("game.endGame.title"),
                isPresented: $isEndGameConfirmationPresented,
                titleVisibility: .visible
            ) {
                Button(localized("game.endGame.saveAndExit"), action: saveAndExit)
                    .accessibilityIdentifier("game.endGame.saveAndExit")
                Button(localized("game.endGame.confirm"), role: .destructive, action: endGame)
                    .accessibilityIdentifier("game.endGame.confirm")
                Button(localized("common.buttons.cancel"), role: .cancel) {}
            } message: {
                Text(localized("game.endGame.message"))
            }
            .animation(reduceMotion ? nil : DesignBook.Motion.smooth, value: stage)
            .onChange(of: scenePhase) { _, phase in
                guard phase != .active else { return }
                // A countdown never runs out unseen; it starts again from Next Team.
                pendingTurn = nil
                engine.handleLeavingForeground()
            }
            .onChange(of: engine.phase) { previous, phase in
                announceTimeUp(from: previous, to: phase)
            }
            .modifier(LoopHaptics(engine: engine, stage: stage, hasEndedGame: hasEndedGame))
    }
}

// MARK: - Haptics
/// The loop's own haptics, apart from the body so it type-checks in time.
private struct LoopHaptics: ViewModifier {
    let engine: GameEngine
    let stage: GameLoopView.Stage
    let hasEndedGame: Bool

    func body(content: Content) -> some View {
        content
            .haptic(.warning, trigger: engine.phase, when: gaveUp)
            .haptic(.warning, trigger: hasEndedGame, when: ended)
            .haptic(.selection, trigger: stage, when: movedOn)
    }
}

// MARK: - Haptic conditions
private extension LoopHaptics {
    func gaveUp(from old: GameState.Phase, to new: GameState.Phase) -> Bool {
        old == .playing && new == .turnResults && engine.state.turn?.endReason == .gaveUp
    }

    func ended(from _: Bool, to new: Bool) -> Bool {
        new
    }

    /// A move the person made: starting a round or a turn, or Continue.
    func movedOn(from old: GameLoopView.Stage, to _: GameLoopView.Stage) -> Bool {
        [GameLoopView.Stage.roundIntro, .nextTeam, .turnResults].contains(old)
    }
}

// MARK: - Stage
extension GameLoopView {
    /// Where the loop is: the engine's phase, plus the two moments only the
    /// screen knows, a round's intro and the countdown before a turn.
    enum Stage: Equatable {
        case setup
        case roundIntro
        case nextTeam
        case countdown
        case playing
        case turnResults
        case finished
    }
}

// MARK: - Content
private extension GameLoopView {
    struct PendingTurn: Equatable {
        let explainerIndex: Int?
    }

    var stage: Stage {
        switch engine.phase {
        case .setup: .setup
        case .nextTeam:
            if pendingTurn != nil {
                .countdown
            } else if needsRoundIntro {
                .roundIntro
            } else {
                .nextTeam
            }
        case .playing: .playing
        case .turnResults: .turnResults
        case .finished: .finished
        }
    }

    /// A round opens with its intro until it is read, unless a turn of it
    /// has been played already (a game resumed mid-round).
    var needsRoundIntro: Bool {
        let round = engine.state.round
        return introducedRound != round && !engine.state.turnLog.contains { $0.round == round }
    }

    @ViewBuilder
    var phaseContent: some View {
        switch stage {
        case .roundIntro:
            RoundIntroView(round: engine.state.round) {
                introducedRound = engine.state.round
            }
            .id(engine.state.round)
            .transition(phaseTransition)
        case .nextTeam:
            if let team = engine.state.currentTeam {
                NextTeamView(round: engine.state.round, team: team, onStart: startTurn)
                    .id(team.id)
                    .transition(phaseTransition)
            }
        case .countdown:
            if let team = engine.state.currentTeam {
                TurnCountdownView(
                    team: team,
                    explainerName: countdownExplainerName(for: team),
                    round: engine.state.round,
                    onFinished: beginPendingTurn
                )
                .transition(.opacity)
            }
        case .playing:
            GameView()
                .transition(reduceMotion ? .opacity : .scale(scale: 1.04).combined(with: .opacity))
        case .turnResults:
            if let team = engine.state.currentTeam {
                TeamTurnResultsView(
                    team: team,
                    guessedWords: engine.state.turnGuessedWords,
                    points: engine.state.turnPoints,
                    skippedCount: penalizedSkips,
                    completionReason: engine.state.turn?.endReason ?? .timeExpired
                )
                .transition(phaseTransition)
            }
        case .finished:
            ResultsView()
                .transition(phaseTransition)
        case .setup:
            Color.clear
                .setDefaultBackground()
        }
    }

    /// Skips that cost points this turn; free skips aren't worth reporting.
    var penalizedSkips: Int {
        engine.state.settings.skipPenalty > 0 ? engine.state.turn?.skippedCount ?? 0 : 0
    }

    var phaseTransition: AnyTransition {
        reduceMotion ? .opacity : .push(from: .trailing)
    }
}

// MARK: - Turns
private extension GameLoopView {
    /// Next Team's Start Turn: the countdown first, unless animations are
    /// off for a UI test, which starts the clock at once.
    func startTurn(explainerIndex: Int?) {
        if Self.skipsCountdown {
            engine.beginTurn(explainerIndex: explainerIndex)
        } else {
            pendingTurn = PendingTurn(explainerIndex: explainerIndex)
        }
    }

    func beginPendingTurn() {
        guard let pendingTurn else { return }
        engine.beginTurn(explainerIndex: pendingTurn.explainerIndex)
        self.pendingTurn = nil
    }

    func countdownExplainerName(for team: Team) -> String? {
        if engine.state.canSelectExplainer(for: team) {
            return pendingTurn?.explainerIndex.flatMap { team.players[safe: $0]?.name }
        }
        return engine.state.explainer(for: team)?.name
    }

    static var skipsCountdown: Bool {
        #if DEBUG
        UITestConfiguration.disablesAnimations
        #else
        false
        #endif
    }
}

// MARK: - Leaving the game
private extension GameLoopView {
    /// The flow's standard Close, offered only between turns (a turn has its
    /// own Give Up). Mid-game it asks first, offering Save and Exit; once
    /// the game is over it simply returns to Home.
    @ToolbarContentBuilder
    var leavingToolbar: some ToolbarContent {
        if stage == .roundIntro || stage == .nextTeam || stage == .turnResults {
            CloseToolbarItem(
                accessibilityLabel: localized("game.endGame.button"),
                accessibilityIdentifier: "game.endGame"
            ) {
                isEndGameConfirmationPresented = true
            }
        } else if stage == .finished {
            CloseToolbarItem(action: returnToMain)
        }
    }

    /// Leaves the game as it is; it stays saved and Home offers to resume it.
    func saveAndExit() {
        engine.handleLeavingForeground()
        returnToMain()
    }

    func endGame() {
        hasEndedGame = true
        engine.abandon()
        returnToMain()
    }

    /// Waits for the save (or the clear) to land first, so Home's resume card
    /// never reads the file before it. Dismisses without popping the stack,
    /// which would flash Team Setup as the flow closes.
    func returnToMain() {
        Task {
            await engine.waitForPendingWrites()
            navigator.dismiss()
        }
    }
}

// MARK: - Feedback
private extension GameLoopView {
    /// Announces a turn the clock ended, since time-up is a time-critical
    /// change. It plays no haptic: the person didn't make it.
    func announceTimeUp(from previous: GameState.Phase, to phase: GameState.Phase) {
        guard previous == .playing, phase == .turnResults else { return }
        switch engine.state.turn?.endReason {
        case .timeExpired, nil:
            AccessibilityNotification.Announcement(localized("game.turnResults.timeUp")).post()
        case .allWordsGuessed, .gaveUp:
            break
        }
    }
}
