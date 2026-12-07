//
//  TurnCountdownView.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The moment between handing over the phone and the clock starting:
/// 3, 2, 1, Go, in the team's colour, with the round's rule in view. The
/// explainer gets the phone the right way up and the guessers lean in. A tap
/// anywhere starts the turn at once.
struct TurnCountdownView: View {
    let team: Team
    let explainerName: String?
    let round: GameRound
    let onFinished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 3, 2, 1, then 0 for Go.
    @State private var beat = 3
    @State private var beatProgress: Double = 1
    @State private var hasFinished = false

    private static let firstCount = 3

    var body: some View {
        Button(action: finish) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background {
            team.color.opacity(DesignBook.Opacity.tint)
                .ignoresSafeArea()
        }
        .setDefaultBackground()
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(localized("countdown.startNow")))
        .accessibilityIdentifier("countdown")
        .task { await runCountdown() }
    }
}

// MARK: - Composition
private extension TurnCountdownView {
    var content: some View {
        VStack(spacing: DesignBook.Spacing.xl) {
            Spacer(minLength: 0)
            header
            dial
            roundChip
            Spacer(minLength: 0)
            Text(localized("countdown.startNow"))
                .font(DesignBook.Font.footnote)
                .foregroundStyle(DesignBook.Color.Text.secondary)
                .padding(.bottom, DesignBook.Spacing.lg)
        }
        .paddingHorizontalDefault()
    }

    var header: some View {
        VStack(spacing: DesignBook.Spacing.xs) {
            Text(localized("countdown.getReady"))
                .font(DesignBook.Font.title3)
                .foregroundStyle(DesignBook.Color.Text.secondary)
                .eyebrowUppercase()
                .tracking(1.6)
            if let explainerName {
                Text(explainerName)
                    .font(DesignBook.Font.displayMedium)
                    .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(localized("countdown.explainsFor \(team.name)"))
                .font(DesignBook.Font.body)
                .foregroundStyle(DesignBook.Color.Text.secondary)
                .multilineTextAlignment(.center)
        }
    }

    var dial: some View {
        ZStack {
            Circle()
                .stroke(team.color.opacity(DesignBook.Opacity.light), lineWidth: DesignBook.Size.timerRingWidth)
            Circle()
                .trim(from: 0, to: beatProgress)
                .stroke(team.color, style: StrokeStyle(lineWidth: DesignBook.Size.timerRingWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Group {
                if beat > 0 {
                    Text(verbatim: "\(beat)")
                        .font(DesignBook.Font.countdown)
                } else {
                    Text(localized("countdown.go"))
                        .font(DesignBook.Font.displayLarge)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .padding(.horizontal, DesignBook.Spacing.lg)
                }
            }
            .foregroundStyle(DesignBook.Color.teamText(for: team.color))
            .id(beat)
            .transition(numberTransition)
        }
        .frame(width: DesignBook.Size.countdownRing, height: DesignBook.Size.countdownRing)
        .accessibilityHidden(true)
    }

    /// The round's rule, the last thing the explainer reads before the word.
    var roundChip: some View {
        Label {
            Text(localized("countdown.round \(round.rawValue) \(round.name)"))
        } icon: {
            Image(systemName: round.symbol)
        }
        .font(DesignBook.Font.headline)
        .foregroundStyle(DesignBook.Color.Text.primary)
        .padding(.horizontal, DesignBook.Spacing.lg)
        .padding(.vertical, DesignBook.Spacing.sm)
        .background(DesignBook.Color.Background.card, in: .capsule)
        .accessibilityHidden(true)
    }

    var numberTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .scale(scale: 1.8).combined(with: .opacity),
            removal: .scale(scale: 0.5).combined(with: .opacity)
        )
    }

    var accessibilityLabel: String {
        [localized("countdown.getReady"), explainerName, localized("countdown.explainsFor \(team.name)")]
            .compactMap { $0 }
            .joined(separator: ", ")
    }
}

// MARK: - Countdown
private extension TurnCountdownView {
    func runCountdown() async {
        for value in stride(from: Self.firstCount, through: 1, by: -1) {
            withAnimation(reduceMotion ? nil : DesignBook.Motion.countdownPop) {
                beat = value
            }
            beatProgress = 1
            withAnimation(DesignBook.Motion.countdownSweep) {
                beatProgress = 0
            }
            SoundPlayer.shared.play(.countdown)
            guard (try? await Task.sleep(for: DesignBook.Motion.countdownBeat)) != nil else { return }
        }
        withAnimation(reduceMotion ? nil : DesignBook.Motion.countdownPop) {
            beat = 0
        }
        SoundPlayer.shared.play(.go)
        guard (try? await Task.sleep(for: DesignBook.Motion.countdownGoHold)) != nil else { return }
        finish()
    }

    func finish() {
        guard !hasFinished else { return }
        hasFinished = true
        onFinished()
    }
}
