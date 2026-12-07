//
//  TeamTurnResultsView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 16.11.25.
//

import DesignBook
import Navigation
import SwiftUI

/// The end of a turn: how it ended, what it scored, the words it got, and
/// where that leaves the race, with who is up next. A turn that empties the
/// hat ends the round, and the screen celebrates it.
struct TeamTurnResultsView: View {
    @Environment(GameEngine.self) private var engine
    @Environment(Navigator.self) private var navigator
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let team: Team
    let guessedWords: [Word]
    /// Guesses less skip penalties; equals the guess count without penalties.
    let points: Int
    /// Penalized skips this turn; zero when skipping costs nothing.
    let skippedCount: Int
    let completionReason: PlayCompletionReason

    @State private var hasCelebrated = false
    @State private var shownWordCount = 0
    @State private var confettiBurst = 0

    private var isRoundComplete: Bool { completionReason == .allWordsGuessed }
    /// What Continue leads to, read from the rules rather than guessed.
    private var upNext: GameState { GameRules.continueAfterTurn(engine.state) }

    var body: some View {
        resultsScroll
            .navigationTitle(localized("game.turnResults.title"))
            .inlineNavigationTitle()
            .setDefaultBackground()
            .toolbar {
                StandingsToolbarItem { navigator.presentSheet(.standings) }
            }
            .onChange(of: navigator.presentedSheet == nil) { _, isClosed in
                if isClosed { confettiBurst += 1 }
            }
            .task { await celebrate() }
    }
}

// MARK: - Composition
private extension TeamTurnResultsView {
    var resultsScroll: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.lg) {
                header
                scoreCard
                wordsSection
                standingsSection
                upNextCard
            }
            .paddingHorizontalDefault()
            .padding(.top, DesignBook.Spacing.lg)
            .padding(.bottom, DesignBook.Spacing.xxl)
        }
        // Inside the action bar's content, so the confetti falls behind the button.
        .overlay {
            if isRoundComplete {
                ConfettiView(isActive: hasCelebrated, palette: confettiPalette, retriggerId: confettiBurst)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
        .actionBar {
            continueButton
                .paddingHorizontalDefault()
        }
    }

    var header: some View {
        VStack(spacing: DesignBook.Spacing.sm) {
            ZStack {
                HeroGlow(.team, fill: team.color, opacity: DesignBook.Opacity.light)
                Circle()
                    .fill(team.color.opacity(DesignBook.Opacity.highlight))
                    .frame(width: DesignBook.Size.heroBadge, height: DesignBook.Size.heroBadge)
                Circle()
                    .strokeBorder(
                        team.color.opacity(DesignBook.Opacity.emphasis),
                        lineWidth: DesignBook.Size.strokeRegular
                    )
                    .frame(width: DesignBook.Size.heroBadge, height: DesignBook.Size.heroBadge)
                Image(systemName: headerSymbol)
                    .font(DesignBook.IconFont.large)
                    .fontWeight(.bold)
                    .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                    .symbolEffect(.bounce, options: .nonRepeating, value: hasCelebrated)
            }
            // The verdict lands: it drops in large and settles.
            .scaleEffect(hasCelebrated || reduceMotion ? 1 : 1.5)
            .opacity(hasCelebrated || reduceMotion ? 1 : 0)
            .accessibilityHidden(true)
            .decorativeHeroSizing()

            Text(headerTitle)
                .font(DesignBook.Font.displayMedium)
                .foregroundStyle(DesignBook.Color.Text.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("turnResults.title")
        }
    }

    var scoreCard: some View {
        GameCard {
            VStack(spacing: DesignBook.Spacing.xs) {
                Text(String(format: localized("game.turnResults.teamTitle"), team.name))
                    .font(DesignBook.Font.title3)
                    .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                    .multilineTextAlignment(.center)

                HStack(alignment: .firstTextBaseline, spacing: DesignBook.Spacing.sm) {
                    AnimatedScoreText(
                        value: points,
                        font: DesignBook.Font.heroScore,
                        color: DesignBook.Color.teamText(for: team.color),
                        duration: DesignBook.Motion.scoreCountMedium
                    )
                    Text(scoreUnit)
                        .font(DesignBook.Font.title3)
                        .foregroundStyle(DesignBook.Color.Text.tertiary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(scoreAccessibilityLabel))

                if skippedCount > 0 {
                    Text(localized("game.turnResults.breakdown \(guessedWords.count) \(skippedCount)"))
                        .font(DesignBook.Font.subheadline)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    var wordsSection: some View {
        if guessedWords.isEmpty {
            GameCard {
                VStack(spacing: DesignBook.Spacing.sm) {
                    Image(systemName: "moon.stars.fill")
                        .font(DesignBook.IconFont.large)
                        .foregroundStyle(DesignBook.Color.Text.tertiary)
                        .accessibilityHidden(true)
                    Text(localized("game.turnResults.noWordsGuessed"))
                        .font(DesignBook.Font.body)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(DesignBook.Spacing.sm)
                .frame(maxWidth: .infinity)
            }
        } else {
            GameCard {
                VStack(alignment: .leading, spacing: DesignBook.Spacing.md) {
                    Text(localized("game.turnResults.wordsGuessed"))
                        .font(DesignBook.Font.title3)
                        .foregroundStyle(DesignBook.Color.Text.primary)
                        .accessibilityAddTraits(.isHeader)
                    FlowLayout(spacing: DesignBook.Spacing.sm) {
                        ForEach(Array(guessedWords.enumerated()), id: \.element.id) { index, word in
                            wordChip(word, isShown: index < shownWordCount)
                        }
                    }
                }
            }
        }
    }

    /// A guessed word as a slip from the hat; they pop in one after another.
    func wordChip(_ word: Word, isShown: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignBook.Spacing.xs) {
            Image(systemName: "checkmark")
                .accessibilityHidden(true)
            Text(word.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(DesignBook.Font.body)
        .foregroundStyle(DesignBook.Color.Text.primary)
        .padding(.horizontal, DesignBook.Spacing.md)
        .padding(.vertical, DesignBook.Spacing.sm)
        .background(
            team.color.opacity(DesignBook.Opacity.light),
            in: .rect(cornerRadius: DesignBook.Size.smallCardCornerRadius, style: .continuous)
        )
        .scaleEffect(isShown || reduceMotion ? 1 : 0.5)
        .opacity(isShown ? 1 : 0)
    }

    var standingsSection: some View {
        VStack(alignment: .leading, spacing: DesignBook.Spacing.sm) {
            Text(standingsTitle)
                .font(DesignBook.Font.title3)
                .foregroundStyle(DesignBook.Color.Text.primary)
                .accessibilityAddTraits(.isHeader)
            RaceStandings(scoreboard: engine.scoreboard, playedTeamId: team.id, gained: points)
        }
    }

    /// Who Continue hands the phone to, or the round or results it opens.
    @ViewBuilder
    var upNextCard: some View {
        let next = upNext
        GameCard {
            HStack(spacing: DesignBook.Spacing.md) {
                SettingsIconTile(systemImage: upNextSymbol(next), tint: upNextTint(next))
                VStack(alignment: .leading, spacing: DesignBook.Spacing.xxs) {
                    Text(localized("game.turnResults.upNext"))
                        .font(DesignBook.Font.caption1Semibold)
                        .foregroundStyle(DesignBook.Color.Text.tertiary)
                        .eyebrowUppercase()
                        .tracking(1.2)
                    Text(upNextTitle(next))
                        .font(DesignBook.Font.headline)
                        .foregroundStyle(DesignBook.Color.Text.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let detail = upNextDetail(next) {
                        Text(detail)
                            .font(DesignBook.Font.subheadline)
                            .foregroundStyle(DesignBook.Color.Text.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
        }
    }

    var continueButton: some View {
        PrimaryButton(
            title: localized(upNext.phase == .finished ? "game.turnResults.seeResults" : "common.buttons.continue"),
            icon: upNext.phase == .finished ? "trophy.fill" : "arrow.right.circle.fill"
        ) {
            engine.continueAfterTurn()
        }
        .keyboardShortcut(.defaultAction)
        .accessibilityIdentifier("turnResults.continue")
    }
}

// MARK: - Copy
private extension TeamTurnResultsView {
    var standingsTitle: String {
        isRoundComplete
            ? localized("game.turnResults.afterRound \(engine.state.round.rawValue)")
            : localized("game.turnResults.race")
    }

    var headerTitle: String {
        switch completionReason {
        case .allWordsGuessed: localized("game.turnResults.roundComplete \(engine.state.round.rawValue)")
        case .timeExpired: localized("game.turnResults.timeUp")
        case .gaveUp: localized("game.turnResults.ended")
        }
    }

    var headerSymbol: String {
        switch completionReason {
        case .allWordsGuessed: "checkmark.seal.fill"
        case .timeExpired: "hourglass.bottomhalf.filled"
        case .gaveUp: "flag.fill"
        }
    }

    var scoreUnit: String {
        skippedCount > 0
            ? localized("game.turnResults.pointsUnit \(points)")
            : localized("game.turnResults.wordsUnit \(points)")
    }

    var scoreAccessibilityLabel: String {
        skippedCount > 0
            ? localized("game.turnResults.points.a11y \(points)")
            : localized("game.turnResults.words.a11y \(points)")
    }

    var confettiPalette: [Color] {
        [team.color, team.color.opacity(DesignBook.Opacity.emphasis)] + ConfettiView.defaultPalette
    }

    func upNextSymbol(_ next: GameState) -> String {
        if next.phase == .finished { return "trophy.fill" }
        if next.round != engine.state.round { return next.round.symbol }
        return "person.wave.2.fill"
    }

    func upNextTint(_ next: GameState) -> Color {
        if next.phase == .nextTeam, next.round == engine.state.round, let team = next.currentTeam {
            return team.color
        }
        return DesignBook.Color.Text.accent
    }

    func upNextTitle(_ next: GameState) -> String {
        if next.phase == .finished { return localized("game.turnResults.upNext.results") }
        if next.round != engine.state.round {
            return localized("game.nextTeam.round \(next.round.rawValue) \(next.round.name)")
        }
        return next.currentTeam?.name ?? ""
    }

    func upNextDetail(_ next: GameState) -> String? {
        if next.phase == .finished { return localized("game.turnResults.upNext.resultsDetail") }
        if next.round != engine.state.round { return next.round.description }
        guard let team = next.currentTeam else { return nil }
        if next.canSelectExplainer(for: team) { return localized("game.turnResults.upNext.picks") }
        return next.explainer(for: team).map { localized("game.turnResults.upNext.explains \($0.name)") }
    }
}

// MARK: - Celebration
private extension TeamTurnResultsView {
    /// The verdict lands, then the guessed words pop in one by one.
    func celebrate() async {
        guard !hasCelebrated else { return }
        try? await Task.sleep(for: DesignBook.Motion.turnCelebrationDelay)
        withAnimation(reduceMotion ? nil : DesignBook.Motion.bouncy) {
            hasCelebrated = true
        }
        guard !reduceMotion else {
            shownWordCount = guessedWords.count
            return
        }
        for count in 1...max(guessedWords.count, 1) {
            guard (try? await Task.sleep(for: DesignBook.Motion.wordStagger)) != nil else { return }
            withAnimation(DesignBook.Motion.snappy) {
                shownWordCount = count
            }
        }
    }
}
