//
//  GameView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import DesignBook
import Navigation
import SwiftUI

/// The timed turn. Renders the engine's state and forwards intents; the clock,
/// scoring, and the end of the turn all live in `GameEngine`.
struct GameView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(Navigator.self) private var navigator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var isGiveUpConfirmationPresented = false
    /// Whether opening the give-up alert paused a running clock, so Cancel resumes it.
    @State private var didPauseForGiveUp = false
    /// The word changed during this pause, until the turn goes on.
    @State private var changedWordId: Word.ID?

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
            .modifier(
                WordChangeTracking(
                    word: engine.state.currentWord,
                    isPaused: engine.isPaused,
                    changedWordId: $changedWordId
                )
            )
            .alert(localized("game.giveUp.title"), isPresented: $isGiveUpConfirmationPresented) {
                giveUpAlertActions
            } message: {
                Text(localized("game.giveUp.confirmationMessage"))
            }
            .overlay { pausedOverlay }
            .animation(reduceMotion ? nil : DesignBook.Motion.smooth, value: engine.isPaused)
    }
}

// MARK: - Subviews
private extension GameView {
    @ViewBuilder
    var pausedOverlay: some View {
        if isShowingPausedOverlay {
            GamePausedOverlay(
                changeNote: changeNote,
                onResume: togglePause,
                onChangeWord: changeWordAction
            )
            .transition(.opacity)
            // A container, so its buttons keep their own identifiers.
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("game.pausedOverlay")
        }
    }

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
                // A changed word is dealt as a new card.
                word: engine.state.currentWord.map { DeckWord(id: "\($0.id.uuidString)-\($0.text)", text: $0.text) },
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

    /// Change Word, offered only while the paused turn has a word to change.
    var changeWordAction: (() -> Void)? {
        guard GameRules.canFixCurrentWord(engine.state) else { return nil }
        return { navigator.presentSheet(.fixWord) }
    }

    var changeNote: String? {
        guard let changedWordId, changedWordId == engine.state.currentWordId else { return nil }
        let explainer = engine.state.currentTeam.flatMap(engine.state.explainer(for:))
        return explainer.map { localized("game.paused.wordChanged \($0.name)") }
            ?? localized("game.paused.wordChanged.generic")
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

// MARK: - Word changes
/// Notices the word on the card being changed during a pause: the success
/// haptic, and which word changed, so the paused screen can say so until
/// the turn goes on.
private struct WordChangeTracking: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let word: Word?
    let isPaused: Bool
    @Binding var changedWordId: Word.ID?

    func body(content: Content) -> some View {
        content
            .haptic(.success, trigger: word, when: wasChanged)
            .onChange(of: word) { old, new in
                noteChange(from: old, to: new)
            }
            .onChange(of: isPaused) { _, isPaused in
                if !isPaused { changedWordId = nil }
            }
    }
}

// MARK: - Change detection
private extension WordChangeTracking {
    /// The same word with new text: it was changed, not dealt.
    func wasChanged(from old: Word?, to new: Word?) -> Bool {
        guard let old, let new else { return false }
        return old.id == new.id && old.text != new.text
    }

    func noteChange(from old: Word?, to new: Word?) {
        if wasChanged(from: old, to: new) {
            withAnimation(reduceMotion ? nil : DesignBook.Motion.bouncy) {
                changedWordId = new?.id
            }
        } else if old?.id != new?.id {
            changedWordId = nil
        }
    }
}
