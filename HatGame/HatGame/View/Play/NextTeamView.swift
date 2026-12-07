//
//  NextTeamView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 15.11.25.
//

import DesignBook
import Navigation
import SwiftUI

struct NextTeamView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(GameManager.self) private var gameManager
    @Environment(GameEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let round: GameRound
    let team: Team
    /// Starts the turn with the chosen explainer (on the team's first turn).
    let onStart: (Int?) -> Void

    @State private var selectedExplainerIndex: Int = 0
    @State private var isRandomizingExplainer: Bool = false
    /// Play stays disabled for a moment after the screen appears, so a double
    /// tap on the previous screen's Continue (same spot) can't start the turn.
    @State private var isPlayArmed = false
    /// Changing this starts an explainer shuffle; the task is cancelled on disappear.
    @State private var explainerShuffleId: UUID?
    @ScaledMetric(relativeTo: .body) private var selectionIndicatorSize = DesignBook.Size.selectionIndicatorSize

    private var isFirstPlay: Bool { engine.state.canSelectExplainer(for: team) }
    /// Who the phone goes to: the pick so far on a first turn, else the rotation's.
    private var handOffPlayer: Player? {
        isFirstPlay ? team.players[safe: selectedExplainerIndex] : currentExplainer
    }
    private var carriedSeconds: Int? { engine.state.carryOverSeconds[team.id] }
    private var currentExplainer: Player? { engine.state.explainer(for: team) }
    private var currentGuessers: [Player] { engine.state.guessers(for: team) }
    private var hasGameStarted: Bool { engine.scoreboard.hasAnyScore }

    var body: some View {
        content
            .navigationTitle(localized("game.nextTeam.title"))
            .setDefaultStyle()
            // A pick by tap, or where the shuffle lands; silent while it spins.
            .haptic(.selection, trigger: selectedExplainerIndex) { _, _ in !isRandomizingExplainer }
            .toolbar {
                StandingsToolbarItem { navigator.presentSheet(.standings) }
            }
            .onAppear {
                if let explainerIndex = engine.state.explainerIndex(for: team) {
                    selectedExplainerIndex = explainerIndex
                }
            }
            .task(id: explainerShuffleId) {
                await shuffleExplainer()
            }
            .task {
                try? await Task.sleep(for: .milliseconds(400))
                isPlayArmed = true
            }
    }
}

// MARK: - Composition
private extension NextTeamView {
    var content: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.lg) {
                hero
                // A first turn picks its explainer before anything else.
                if isFirstPlay {
                    rolesCard
                    roundStatusCard
                } else {
                    roundStatusCard
                    rolesCard
                }
            }
            .paddingHorizontalDefault()
            .padding(.bottom, DesignBook.Spacing.xxl)
        }
        .actionBar {
            playButton
                .paddingHorizontalDefault()
        }
    }

    /// The hand-off: whose hands the phone goes to, in the team's colour.
    /// On a first turn it follows the pick below as it changes.
    var hero: some View {
        VStack(spacing: DesignBook.Spacing.sm) {
            ZStack {
                HeroGlow(.team, fill: team.color, opacity: DesignBook.Opacity.light)
                Circle()
                    .fill(team.color.opacity(DesignBook.Opacity.tint))
                    .frame(width: DesignBook.Size.heroEmblem, height: DesignBook.Size.heroEmblem)
                Circle()
                    .strokeBorder(
                        team.color.opacity(DesignBook.Opacity.disabled),
                        lineWidth: DesignBook.Size.strokeThick
                    )
                    .frame(width: DesignBook.Size.heroEmblem, height: DesignBook.Size.heroEmblem)
                Text(verbatim: initial)
                    .font(DesignBook.Font.displayLarge)
                    .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                    .contentTransition(.interpolate)
            }
            .accessibilityHidden(true)
            .decorativeHeroSizing()

            VStack(spacing: DesignBook.Spacing.xxs) {
                Text(localized("game.nextTeam.passTo"))
                    .font(DesignBook.Font.subheadlineSemibold)
                    .foregroundStyle(DesignBook.Color.Text.secondary)
                    .eyebrowUppercase()
                    .tracking(1.4)
                Text(handOffPlayer?.name ?? team.name)
                    .font(DesignBook.Font.displayLarge)
                    .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.interpolate)
                    .accessibilityIdentifier("nextTeam.explainer")
                Text(localized("game.nextTeam.explainsFor \(team.name)"))
                    .font(DesignBook.Font.title3)
                    .foregroundStyle(DesignBook.Color.Text.secondary)
                    .multilineTextAlignment(.center)
            }
            .accessibilityElement(children: .combine)

            if hasGameStarted {
                scorePill
            }
        }
        .padding(.top, DesignBook.Spacing.sm)
    }

    var initial: String {
        (handOffPlayer?.name ?? team.name).first.map { String($0).uppercased() } ?? ""
    }

    var scorePill: some View {
        HStack(spacing: DesignBook.Spacing.xs) {
            Image(systemName: "star.fill")
                .font(DesignBook.Font.subheadlineSemibold)
            AnimatedScoreText(
                value: engine.scoreboard.totalScore(for: team),
                font: DesignBook.Font.title3,
                color: DesignBook.Color.teamText(for: team.color)
            )
            Text(localized("game.currentScoreLabel.suffix"))
                .font(DesignBook.Font.subheadlineSemibold)
                .foregroundStyle(DesignBook.Color.Text.tertiary)
                .eyebrowUppercase()
                .tracking(1.2)
        }
        .foregroundStyle(DesignBook.Color.teamText(for: team.color))
        .padding(.horizontal, DesignBook.Spacing.md)
        .padding(.vertical, DesignBook.Spacing.sm)
        .background {
            Capsule().fill(team.color.opacity(DesignBook.Opacity.light))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(localized("game.currentScoreLabel \(engine.scoreboard.totalScore(for: team))")))
    }

    /// The round's rule, the last thing to read before the turn, with how
    /// much of the hat is left and any time carried over.
    var roundStatusCard: some View {
        GameCard {
            VStack(alignment: .leading, spacing: DesignBook.Spacing.md) {
                HStack(alignment: .top, spacing: DesignBook.Spacing.md) {
                    SettingsIconTile(systemImage: round.symbol, tint: DesignBook.Color.Text.accent)
                    VStack(alignment: .leading, spacing: DesignBook.Spacing.xxs) {
                        Text(localized("game.nextTeam.round \(round.rawValue) \(round.name)"))
                            .font(DesignBook.Font.title3)
                            .foregroundStyle(DesignBook.Color.Text.primary)
                            .accessibilityIdentifier("nextTeam.roundTitle")
                        Text(round.description)
                            .font(DesignBook.Font.subheadline)
                            .foregroundStyle(DesignBook.Color.Text.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                hatProgress
                if let carriedSeconds {
                    Label(localized("game.nextTeam.carriedOver \(carriedSeconds)"), systemImage: "timer")
                        .font(DesignBook.Font.subheadlineSemibold)
                        .foregroundStyle(DesignBook.Color.Text.primary)
                }
            }
        }
    }

    var hatProgress: some View {
        let total = max(engine.state.words.count, 1)
        let left = engine.state.remainingWordCount
        return VStack(alignment: .leading, spacing: DesignBook.Spacing.xs) {
            HStack {
                Text(localized("game.nextTeam.wordsLeft"))
                    .font(DesignBook.Font.caption1Semibold)
                    .foregroundStyle(DesignBook.Color.Text.tertiary)
                    .eyebrowUppercase()
                    .tracking(1.2)
                Spacer()
                Text(verbatim: "\(left)/\(engine.state.words.count)")
                    .font(DesignBook.Font.subheadlineSemibold)
                    .monospacedDigit()
                    .foregroundStyle(DesignBook.Color.Text.secondary)
            }
            ProgressView(value: Double(left), total: Double(total))
                .tint(team.color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(localized("game.nextTeam.wordsLeft.a11y \(left) \(engine.state.words.count)")))
    }

    @ViewBuilder
    var rolesCard: some View {
        if isFirstPlay {
            roleSelectionCard
        } else {
            TeamRolesCard(team: team, explainer: currentExplainer, guessers: currentGuessers)
        }
    }

    var roleSelectionCard: some View {
        GameCard {
            VStack(alignment: .leading, spacing: DesignBook.Spacing.lg) {
                HStack {
                    VStack(alignment: .leading, spacing: DesignBook.Spacing.xs) {
                        Text(localized("game.nextTeam.selectExplainer"))
                            .font(DesignBook.Font.title3)
                            .foregroundStyle(DesignBook.Color.Text.primary)

                        Text(localized("game.nextTeam.selectExplainer.description"))
                            .font(DesignBook.Font.subheadline)
                            .foregroundStyle(DesignBook.Color.Text.secondary)
                    }

                    Spacer()

                    shuffleExplainerButton
                }

                GlassContainer(spacing: DesignBook.Spacing.xs) {
                    VStack(spacing: DesignBook.Spacing.sm) {
                        ForEach(Array(team.players.enumerated()), id: \.element.id) { index, player in
                            Button {
                                guard !isRandomizingExplainer else { return }
                                withAnimation(reduceMotion ? nil : DesignBook.Motion.snappy) {
                                    selectedExplainerIndex = index
                                }
                            } label: {
                                playerSelectionRow(
                                    player: player,
                                    index: index,
                                    isSelected: selectedExplainerIndex == index
                                )
                            }
                            .buttonStyle(.glassCard(selection: selectedExplainerIndex == index ? team.color : nil))
                            .disabled(isRandomizingExplainer)
                            .accessibilityAddTraits(selectedExplainerIndex == index ? .isSelected : [])
                        }
                    }
                }
            }
        }
    }

    var shuffleExplainerButton: some View {
        Button(action: randomizeExplainer) {
            Image(systemName: isRandomizingExplainer ? "sparkles" : "shuffle")
                .font(DesignBook.Font.body)
                .symbolEffect(.pulse, options: .repeating, isActive: isRandomizingExplainer && !reduceMotion)
        }
        .glassIconButtonStyle()
        .disabled(isRandomizingExplainer || team.players.count < 2)
        .accessibilityLabel(Text(localized("game.nextTeam.shuffleExplainer")))
        .help(localized("game.nextTeam.shuffleExplainer"))
    }

    func playerSelectionRow(player: Player, index: Int, isSelected: Bool) -> some View {
        HStack(spacing: DesignBook.Spacing.md) {
            ZStack {
                Circle()
                    .stroke(
                        isSelected ? team.color : DesignBook.Color.Text.tertiary.opacity(DesignBook.Opacity.medium),
                        lineWidth: DesignBook.Size.strokeThick
                    )
                    .frame(width: selectionIndicatorSize, height: selectionIndicatorSize)

                if isSelected {
                    Circle()
                        .fill(team.color)
                        .frame(width: selectionIndicatorSize * 2 / 3, height: selectionIndicatorSize * 2 / 3)
                }
            }

            Text(player.name)
                .font(isSelected ? DesignBook.Font.bodySemibold : DesignBook.Font.body)
                .foregroundStyle(DesignBook.Color.Text.primary)

            Spacer()

            roleBadge(isSelected: isSelected)
        }
    }

    func roleBadge(isSelected: Bool) -> some View {
        RoleBadge(style: isSelected ? .explaining(team: team.color) : .guessing)
    }

    var playButton: some View {
        PrimaryButton(title: localized("game.nextTeam.startTurn"), icon: "play.fill") {
            onStart(isFirstPlay ? selectedExplainerIndex : nil)
        }
        .keyboardShortcut(.defaultAction)
        .disabled(isRandomizingExplainer || !isPlayArmed)
        .accessibilityIdentifier("nextTeam.play")
    }
}

// MARK: - Actions
private extension NextTeamView {
    /// Starts the "who explains" shuffle: the highlight cycles through the
    /// players with haptics, then settles on a random pick — mirroring the
    /// starting-team randomizer. Reduce Motion skips straight to the pick.
    func randomizeExplainer() {
        guard !isRandomizingExplainer, team.players.count > 1 else { return }
        withAnimation(reduceMotion ? nil : DesignBook.Motion.standard) {
            isRandomizingExplainer = true
        }
        explainerShuffleId = UUID()
    }

    func shuffleExplainer() async {
        guard explainerShuffleId != nil, team.players.count > 1 else { return }
        let playerCount = team.players.count
        if !reduceMotion {
            for _ in 1...20 {
                guard (try? await Task.sleep(for: DesignBook.Motion.flickerInterval)) != nil else { return }
                withAnimation(DesignBook.Motion.flicker) {
                    selectedExplainerIndex = Int.random(in: 0..<playerCount)
                }
            }
            guard (try? await Task.sleep(for: DesignBook.Motion.pickHold)) != nil else { return }
        }
        withAnimation(reduceMotion ? nil : DesignBook.Motion.bouncy) {
            selectedExplainerIndex = Int.random(in: 0..<playerCount)
            isRandomizingExplainer = false
        }
    }
}
