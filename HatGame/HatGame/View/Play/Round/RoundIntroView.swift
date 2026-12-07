//
//  RoundIntroView.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The curtain before each round's first turn: which round it is, its rule,
/// and how a word may and may not be explained, read by the whole table
/// before anyone holds the phone. Round one opens the game; the later
/// rounds add who leads and who starts with time left over.
struct RoundIntroView: View {
    let round: GameRound
    let onStart: () -> Void

    @Environment(GameEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var hasAppeared = false

    private var startingTeam: Team? { engine.state.currentTeam }
    private var carriedSeconds: Int? {
        startingTeam.flatMap { engine.state.carryOverSeconds[$0.id] }
    }

    var body: some View {
        content
            .navigationTitle(round.title)
            .inlineNavigationTitle()
            .setDefaultBackground()
            .task {
                guard !hasAppeared else { return }
                withAnimation(reduceMotion ? nil : DesignBook.Motion.introSwing) {
                    hasAppeared = true
                }
            }
    }
}

// MARK: - Composition
private extension RoundIntroView {
    var content: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.xl) {
                RoundSteps(current: round)
                hero
                RoundRuleCard(round: round.rules, showsHeader: false)
                situation
            }
            .paddingHorizontalDefault()
            .padding(.top, DesignBook.Spacing.md)
            .padding(.bottom, DesignBook.Spacing.xxl)
        }
        .actionBar {
            PrimaryButton(title: localized("roundIntro.start \(round.rawValue)"), icon: "play.fill", action: onStart)
                .keyboardShortcut(.defaultAction)
                .accessibilityIdentifier("roundIntro.start")
                .paddingHorizontalDefault()
        }
    }

    var hero: some View {
        VStack(spacing: DesignBook.Spacing.md) {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    HeroGlow(.hero)
                    Circle()
                        .fill(DesignBook.Gradient.primary)
                        .frame(width: DesignBook.Size.heroDisc, height: DesignBook.Size.heroDisc)
                        .shadow(.celebration)
                    Text(verbatim: "\(round.rawValue)")
                        .font(DesignBook.Font.heroNumber)
                        .foregroundStyle(DesignBook.Color.onGradient)
                }
                Image(systemName: round.symbol)
                    .font(DesignBook.IconFont.medium)
                    .foregroundStyle(DesignBook.Color.Text.accent)
                    .frame(width: DesignBook.Size.cardMedium, height: DesignBook.Size.cardMedium)
                    .background(DesignBook.Color.Background.card, in: .circle)
                    .shadow(.medium)
                    .rotationEffect(.degrees(hasAppeared || reduceMotion ? 0 : -40))
                    .scaleEffect(hasAppeared || reduceMotion ? 1 : 0.3)
            }
            .scaleEffect(hasAppeared || reduceMotion ? 1 : 0.6)
            .opacity(hasAppeared ? 1 : 0)
            .accessibilityHidden(true)
            .decorativeHeroSizing()

            VStack(spacing: DesignBook.Spacing.xs) {
                Text(round.name)
                    .font(DesignBook.Font.displayMedium)
                    .foregroundStyle(DesignBook.Color.Text.primary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text(round.description)
                    .font(DesignBook.Font.title3)
                    .foregroundStyle(DesignBook.Color.Text.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    /// Where the game stands as the round opens: the hat, and from round
    /// two on, the race and who starts with time in hand.
    @ViewBuilder
    var situation: some View {
        GameCard {
            VStack(alignment: .leading, spacing: DesignBook.Spacing.md) {
                InstructionRow(icon: "tray.full.fill", text: hatLine)
                if let startingTeam {
                    InstructionRow(icon: "flag.checkered", text: startLine(for: startingTeam))
                }
            }
        }
        if engine.scoreboard.hasAnyScore {
            RaceStandings(scoreboard: engine.scoreboard)
        }
    }

    var hatLine: String {
        let count = engine.state.words.count
        return round == .first
            ? localized("roundIntro.hat.first \(count)")
            : localized("roundIntro.hat.again \(count)")
    }

    func startLine(for team: Team) -> String {
        guard let carriedSeconds else { return localized("roundIntro.starts \(team.name)") }
        return localized("roundIntro.startsWithTime \(team.name) \(carriedSeconds)")
    }
}

// MARK: - Round steps
/// The game's three rounds as steps: done, this one, and those to come,
/// each marked by glyph as well as colour (constitution article 8).
struct RoundSteps: View {
    let current: GameRound

    @ScaledMetric(relativeTo: .subheadline) private var stepSize: CGFloat = 30

    var body: some View {
        HStack(spacing: DesignBook.Spacing.sm) {
            ForEach(GameRound.allCases, id: \.rawValue) { round in
                step(for: round)
                if round.next != nil {
                    Capsule()
                        .fill(round.rawValue < current.rawValue ? DesignBook.Color.Status.successFill : track)
                        .frame(width: DesignBook.Spacing.xl, height: DesignBook.Size.strokeThick)
                }
            }
        }
        .accessibilityRepresentation {
            ProgressView(value: Double(current.rawValue), total: Double(GameRound.allCases.count))
                .accessibilityLabel(Text(localized("roundIntro.steps \(current.rawValue) \(GameRound.allCases.count)")))
                .accessibilityValue(Text(current.name))
        }
    }
}

// MARK: - Round steps parts
private extension RoundSteps {
    /// Upcoming steps and the line to them, strong enough to read (article 17).
    var track: Color {
        DesignBook.Color.Text.tertiary
    }

    func fill(isDone: Bool, isCurrent: Bool) -> Color {
        if isDone { return DesignBook.Color.Status.successFill }
        return isCurrent ? DesignBook.Color.Status.accentFill : .clear
    }

    @ViewBuilder
    func step(for round: GameRound) -> some View {
        let isDone = round.rawValue < current.rawValue
        let isCurrent = round == current
        ZStack {
            Circle()
                .fill(fill(isDone: isDone, isCurrent: isCurrent))
            Circle()
                .strokeBorder(isDone || isCurrent ? .clear : track, lineWidth: DesignBook.Size.strokeRegular)
            if isDone {
                Image(systemName: "checkmark")
                    .font(DesignBook.Font.caption1Semibold)
            } else {
                Text(verbatim: "\(round.rawValue)")
                    .font(DesignBook.Font.subheadlineSemibold)
                    .monospacedDigit()
            }
        }
        .foregroundStyle(isDone || isCurrent ? DesignBook.Color.onGradient : DesignBook.Color.Text.secondary)
        .frame(width: stepSize, height: stepSize)
    }
}
