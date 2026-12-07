//
//  CircularTimerView.swift
//  HatGame
//
//  Created by Giga Khizanishvili on 19.05.26.
//

import DesignBook
import SwiftUI

/// Circular ring timer with progress, glowing urgency state, and large readable time.
struct CircularTimerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let remainingSeconds: Int
    let totalSeconds: Int
    let isPaused: Bool
    /// Tint used for the active progress (typically the current team color).
    let tint: Color

    private var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        let value = Double(remainingSeconds) / Double(totalSeconds)
        return min(max(value, 0), 1)
    }

    private var isUrgent: Bool {
        remainingSeconds > 0 && remainingSeconds <= 5
    }

    /// The last ten seconds turn the ring amber before the last five turn it red.
    private var isRunningLow: Bool {
        remainingSeconds > 5 && remainingSeconds <= 10
    }

    /// The urgency pulse only runs while actively counting down — never while
    /// paused, and never under Reduce Motion.
    private var isPulsing: Bool {
        isUrgent && !isPaused && !reduceMotion
    }

    private var displayColor: Color {
        if isUrgent {
            DesignBook.Color.Status.error
        } else if isRunningLow, !isPaused {
            DesignBook.Color.Status.warning
        } else if isPaused {
            DesignBook.Color.Text.tertiary
        } else {
            tint
        }
    }

    /// The digits' color: the ring's color, made readable when it is the team tint.
    private var timeTextColor: Color {
        isUrgent || isRunningLow || isPaused ? displayColor : DesignBook.Color.teamText(for: tint)
    }

    private var formattedTime: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var accessibilityTimeLabel: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return minutes > 0
            ? localized("game.timer.accessibility.minutesSeconds \(minutes) \(seconds)")
            : localized("game.timer.accessibility.seconds \(seconds)")
    }

    var body: some View {
        ZStack {
            trackRing
            progressRing
            timeLabel
        }
        .scaleEffect(isPulsing ? 1.04 : 1.0)
        .animation(
            isPulsing ? DesignBook.Motion.urgentPulse : DesignBook.Motion.quick,
            value: isPulsing
        )
    }
}

// MARK: - Subviews
private extension CircularTimerView {
    var trackRing: some View {
        Circle()
            .stroke(
                DesignBook.Color.Text.tertiary.opacity(DesignBook.Opacity.light),
                style: StrokeStyle(lineWidth: DesignBook.Size.timerRingWidth, lineCap: .round)
            )
    }

    var progressRing: some View {
        Circle()
            .trim(from: 0, to: progress)
            .stroke(
                displayColor,
                style: StrokeStyle(lineWidth: DesignBook.Size.timerRingWidth, lineCap: .round)
            )
            .rotationEffect(.degrees(-90))
            .animation(reduceMotion ? nil : DesignBook.Motion.countdownTick, value: progress)
            .shadow(.timerGlow(displayColor, isUrgent: isUrgent))
            .animation(reduceMotion ? nil : DesignBook.Motion.standard, value: displayColor)
    }

    var timeLabel: some View {
        VStack(spacing: 0) {
            Text(verbatim: formattedTime)
                .font(DesignBook.Font.timer)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(timeTextColor)
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : DesignBook.Motion.snappy, value: remainingSeconds)
                .accessibilityLabel(accessibilityTimeLabel)
                .accessibilityAddTraits(.updatesFrequently)

            if isPaused {
                Text(localized("game.timer.paused"))
                    .font(DesignBook.Font.caption1Semibold)
                    .foregroundStyle(DesignBook.Color.Text.tertiary)
                    .eyebrowUppercase()
                    .tracking(1.2)
            }
        }
        // Keeps the digits inside the ring, so at large text sizes they
        // shrink to fit instead of spilling over the stroke.
        .padding(.horizontal, DesignBook.Spacing.md)
    }
}

#Preview {
    VStack(spacing: 24) {
        CircularTimerView(remainingSeconds: 42, totalSeconds: 60, isPaused: false, tint: .blue)
            .frame(width: 180, height: 180)
        CircularTimerView(remainingSeconds: 4, totalSeconds: 60, isPaused: false, tint: .orange)
            .frame(width: 180, height: 180)
        CircularTimerView(remainingSeconds: 30, totalSeconds: 60, isPaused: true, tint: .blue)
            .frame(width: 180, height: 180)
    }
    .padding()
    .background(DesignBook.Color.Background.primary)
}
