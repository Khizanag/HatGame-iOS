//
//  GameView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import DesignBook
import SwiftUI

/// The timed turn. Renders the engine's state and forwards intents; the clock,
/// scoring, and the end of the turn all live in `GameEngine`.
struct GameView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var isGiveUpConfirmationPresented = false
    /// Whether opening the give-up alert paused a running clock, so Cancel resumes it.
    @State private var didPauseForGiveUp = false

    private var team: Team? { engine.state.currentTeam }
    private var tint: Color { team?.color ?? TeamDefaultColorGenerator.defaultColors[0] }
    private var isShowingPausedOverlay: Bool { engine.isPaused && !isGiveUpConfirmationPresented }

    /// At accessibility sizes the timer shrinks so the word card keeps its room.
    private var timerSize: CGFloat { dynamicTypeSize.isAccessibilitySize ? 120 : 168 }

    var body: some View {
        adaptiveContent
            .accessibilityHidden(isShowingPausedOverlay)
            .navigationTitle(engine.state.round.title)
            .inlineNavigationTitle()
            .setDefaultBackground()
            .toolbar { gameToolbar }
            .onChange(of: engine.remainingSeconds) { _, seconds in
                announceTimeLeft(at: seconds)
            }
            .haptic(.success, trigger: guessedCount) { old, new in new > old }
            .haptic(.selection, trigger: skippedCount) { old, new in new > old }
            .alert(localized("game.giveUp.title"), isPresented: $isGiveUpConfirmationPresented) {
                giveUpAlertActions
            } message: {
                Text(localized("game.giveUp.confirmationMessage"))
            }
            .overlay {
                if isShowingPausedOverlay {
                    GamePausedOverlay(onResume: togglePause)
                        .transition(.opacity)
                        .accessibilityAddTraits(.isModal)
                        .accessibilityIdentifier("game.pausedOverlay")
                }
            }
            .animation(reduceMotion ? nil : DesignBook.Motion.smooth, value: engine.isPaused)
    }
}

// MARK: - Subviews
private extension GameView {
    var content: some View {
        VStack(spacing: DesignBook.Spacing.lg) {
            if let team {
                GameHeaderBar(team: team, points: engine.state.turnPoints)
            }

            CircularTimerView(
                remainingSeconds: engine.remainingSeconds,
                totalSeconds: engine.state.settings.roundDuration,
                isPaused: engine.isPaused,
                tint: tint
            )
            .frame(width: timerSize, height: timerSize)
            .padding(.top, DesignBook.Spacing.sm)

            TurnPlayArea(
                word: engine.state.currentWord.map { DeckWord(id: $0.id.uuidString, text: $0.text) },
                tint: tint,
                skip: engine.state.settings.isSkippingEnabled
                    ? SkipOption(penalty: skipPenalty, isEnabled: engine.canSkip)
                    : nil,
                isEnabled: !engine.isPaused,
                onGuessed: markCurrentWordGuessed,
                onSkip: skipCurrentWord
            )

            GameProgressFooter(
                passed: engine.state.words.count - engine.state.remainingWordCount,
                total: engine.state.words.count,
                tint: tint
            )
        }
        .padding(.top, DesignBook.Spacing.lg)
        .paddingHorizontalDefault()
    }

    /// The turn fits on one screen; at the largest text sizes, where it
    /// can't, it scrolls instead of clipping (constitution article 15).
    var adaptiveContent: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }

    /// Give Up stays text, the HIG's exception for an action no symbol says:
    /// a flag reads as Report, and an xmark would read as leaving the game.
    /// Escape pauses and resumes, since it should never end the turn.
    @ToolbarContentBuilder
    var gameToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(localized("game.giveUp.button"), action: presentGiveUpConfirmation)
                .accessibilityIdentifier("game.giveUp")
        }

        // The clock's control carries its readout, "❚❚ 0:42", so the eye has
        // one place to look (constitution article 29).
        ToolbarItem(placement: .primaryAction) {
            Button(action: togglePause) {
                Label {
                    Text(verbatim: clockText)
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                } icon: {
                    Image(systemName: engine.isPaused ? "play.fill" : "pause.fill")
                }
                .labelStyle(.titleAndIcon)
            }
            .accessibilityLabel(Text(pauseButtonTitle))
            .help(pauseButtonTitle)
            .keyboardShortcut(.cancelAction)
            .accessibilityIdentifier("game.pause")
        }
    }

    var skipPenalty: Int {
        engine.state.settings.skipPenalty
    }

    var clockText: String {
        let seconds = max(0, engine.remainingSeconds)
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    var pauseButtonTitle: String {
        engine.isPaused ? localized("game.timer.resume") : localized("game.timer.pause")
    }

    @ViewBuilder
    var giveUpAlertActions: some View {
        Button(localized("common.buttons.cancel"), role: .cancel, action: cancelGiveUp)
        Button(localized("game.giveUp.button"), role: .destructive) {
            engine.giveUp()
        }
    }
}

// MARK: - Actions
private extension GameView {
    var guessedCount: Int {
        engine.state.turn?.guessedWordIds.count ?? 0
    }

    var skippedCount: Int {
        engine.state.turn?.skippedCount ?? 0
    }

    func markCurrentWordGuessed() {
        guard !engine.isPaused, engine.state.currentWord != nil else { return }
        withAnimation(reduceMotion ? nil : DesignBook.Motion.cardRise) {
            engine.guess()
        }
    }

    func skipCurrentWord() {
        guard engine.canSkip else { return }
        withAnimation(reduceMotion ? nil : DesignBook.Motion.cardRise) {
            engine.skip()
        }
    }

    func togglePause() {
        engine.togglePause()
    }

    /// Pauses the clock while the alert is up, so time can't run out (and end
    /// the turn a second time) behind the confirmation.
    func presentGiveUpConfirmation() {
        didPauseForGiveUp = !engine.isPaused
        engine.pause()
        isGiveUpConfirmationPresented = true
    }

    func cancelGiveUp() {
        if didPauseForGiveUp {
            engine.resume()
        }
        didPauseForGiveUp = false
    }

    /// Speaks the time left at 10 s and 5 s, so a VoiceOver user who can't
    /// watch the ring still hears the turn running out.
    func announceTimeLeft(at seconds: Int) {
        guard !engine.isPaused, seconds == 10 || seconds == 5 else { return }
        AccessibilityNotification.Announcement(localized("game.timer.accessibility.seconds \(seconds)")).post()
    }
}
