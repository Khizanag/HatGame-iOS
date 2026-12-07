//
//  GameHeaderBar.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 19.05.26.
//

import DesignBook
import SwiftUI

/// Compact header shown above the timer: the team name (tinted) and a live
/// badge with the points this turn has earned (guesses less skip penalties).
/// The round is the navigation title, so it isn't repeated here.
struct GameHeaderBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let team: Team
    let points: Int

    var body: some View {
        HStack(alignment: .center) {
            teamName
            Spacer()
            TurnScoreBadge(points: points, reduceMotion: reduceMotion)
        }
    }
}

// MARK: - Subviews
private extension GameHeaderBar {
    var teamName: some View {
        HStack(spacing: DesignBook.Spacing.sm) {
            Circle()
                .fill(team.color)
                .frame(width: DesignBook.Size.dotRegular, height: DesignBook.Size.dotRegular)
                .accessibilityHidden(true)
            Text(team.name)
                .font(DesignBook.Font.title1)
                .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

/// Live "X points this turn" pill. Bounces when the count changes, and each
/// change floats off it as "+1" or "−1". The one score pill, on the turn and
/// on a spectator's screen (constitution article 30).
struct TurnScoreBadge: View {
    let points: Int
    let reduceMotion: Bool
    /// What VoiceOver reads; "X points this turn" by default.
    var accessibilityLabel: String?

    @State private var pops: [ScorePop] = []

    /// Orange once skip penalties push the turn below zero.
    private var tint: Color {
        points < 0 ? DesignBook.Color.Status.warning : DesignBook.Color.Status.success
    }

    var body: some View {
        HStack(spacing: DesignBook.Spacing.xs) {
            Image(systemName: "checkmark.seal.fill")
                .font(DesignBook.Font.subheadlineSemibold)
            Text(points, format: .number)
                .font(DesignBook.Font.title1)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .foregroundStyle(tint)
        .padding(.horizontal, DesignBook.Spacing.md)
        .padding(.vertical, DesignBook.Spacing.sm)
        .background {
            Capsule()
                .fill(tint.opacity(DesignBook.Opacity.light))
                .overlay {
                    Capsule()
                        .strokeBorder(tint.opacity(DesignBook.Opacity.disabled), lineWidth: DesignBook.Size.strokeThin)
                }
        }
        .overlay {
            ForEach(pops) { pop in
                ScorePopView(pop: pop)
            }
        }
        .animation(reduceMotion ? nil : DesignBook.Motion.bouncy, value: points)
        .onChange(of: points) { old, new in
            addPop(delta: new - old)
        }
        .accessibilityLabel(Text(accessibilityLabel ?? localized("game.turn.points.accessibility \(points)")))
    }
}

// MARK: - Pops
private extension TurnScoreBadge {
    func addPop(delta: Int) {
        guard !reduceMotion, delta != 0 else { return }
        let pop = ScorePop(delta: delta)
        pops.append(pop)
        Task {
            try? await Task.sleep(for: DesignBook.Motion.scorePopHold)
            pops.removeAll { $0.id == pop.id }
        }
    }
}

private struct ScorePop: Identifiable {
    let id = UUID()
    let delta: Int
}

/// "+1" rising off the score and fading.
private struct ScorePopView: View {
    let pop: ScorePop

    @State private var hasRisen = false

    var body: some View {
        Text(verbatim: pop.delta > 0 ? "+\(pop.delta)" : "\u{2212}\(abs(pop.delta))")
            .font(DesignBook.Font.title2)
            .monospacedDigit()
            .foregroundStyle(pop.delta > 0 ? DesignBook.Color.Status.success : DesignBook.Color.Status.warning)
            .offset(y: hasRisen ? -DesignBook.Size.cardMedium : 0)
            .scaleEffect(hasRisen ? 1.15 : 0.7)
            .opacity(hasRisen ? 0 : 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(DesignBook.Motion.scorePop) { hasRisen = true }
            }
    }
}
