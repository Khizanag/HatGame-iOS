//
//  GameFinale.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The end of a game, in every mode (constitution article 30): a beat of
/// suspense, the podium rising lowest place first, then the winner in their
/// colour with confetti and a fanfare, and below it the highlights and every
/// round's points. The actions stay off until the reveal is over, so a tap
/// or Return meant for the last turn can't skip past the result. Under
/// Reduce Motion the result is there at once.
struct GameFinale<Actions: View>: View {
    let record: GameRecord
    @ViewBuilder let actions: Actions

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    @State private var risen = 0
    @State private var isRevealed = false
    @State private var isArmed = false

    var body: some View {
        content
            .task { await reveal() }
    }
}

// MARK: - Composition
private extension GameFinale {
    var content: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.xxl) {
                VStack(spacing: DesignBook.Spacing.lg) {
                    header
                    ResultsPodium(record: record, risen: risen)
                }
                if record.hasTurns {
                    section(localized("recap.highlights")) {
                        GameHighlights(record: record)
                    }
                }
                section(localized("recap.standings.final")) {
                    GameRecapScoreboard(record: record)
                }
            }
            .paddingHorizontalDefault()
            .padding(.top, DesignBook.Spacing.lg)
            .padding(.bottom, DesignBook.Spacing.xxl)
        }
        // Inside the action bar's content, so the confetti falls behind the buttons.
        .overlay(alignment: .top) {
            ConfettiView(isActive: isRevealed, palette: confettiPalette, pieceCount: 80)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .actionBar {
            actions
                .disabled(!isArmed)
                .paddingHorizontalDefault()
        }
    }

    var header: some View {
        VStack(spacing: DesignBook.Spacing.md) {
            trophy
            ZStack {
                result
                    .opacity(isRevealed ? 1 : 0)
                    .scaleEffect(isRevealed || reduceMotion ? 1 : 1.3)
                    .accessibilityHidden(!isRevealed)
                Text(localized("finale.suspense"))
                    .font(DesignBook.Font.title2)
                    .foregroundStyle(DesignBook.Color.Text.secondary)
                    .multilineTextAlignment(.center)
                    .opacity(isRevealed ? 0 : 1)
                    .accessibilityHidden(isRevealed)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("results.winner")
    }

    var trophy: some View {
        ZStack {
            HeroGlow(.trophy, fill: DesignBook.Gradient.celebration, opacity: DesignBook.Opacity.vivid)
                .opacity(isRevealed ? 1 : 0)
            Circle()
                .fill(DesignBook.Gradient.celebration)
                .frame(width: DesignBook.Size.heroDiscSmall, height: DesignBook.Size.heroDiscSmall)
                .shadow(.celebration)
            Image(systemName: record.isTie ? "equal" : "trophy.fill")
                .font(DesignBook.IconFont.extraLarge)
                .fontWeight(.bold)
                .foregroundStyle(DesignBook.Color.onGradient)
                .symbolEffect(.bounce.up.byLayer, options: .nonRepeating, value: isRevealed)
        }
        .scaleEffect(isRevealed || reduceMotion ? 1 : 0.82)
        .accessibilityHidden(true)
        .decorativeHeroSizing()
    }

    var result: some View {
        VStack(spacing: DesignBook.Spacing.xs) {
            Text(localized(record.isTie ? "recap.eyebrow.tie" : "recap.eyebrow.winner"))
                .font(DesignBook.Font.subheadlineSemibold)
                .foregroundStyle(DesignBook.Color.Text.secondary)
                .eyebrowUppercase()
                .tracking(1.2)
            Text(record.leadersTitle(locale: locale))
                .font(DesignBook.Font.displayMedium)
                .foregroundStyle(titleColor)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
            Text(record.resultSummary)
                .font(DesignBook.Font.headline)
                .monospacedDigit()
                .foregroundStyle(DesignBook.Color.Text.primary)
                .multilineTextAlignment(.center)
        }
    }

    func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignBook.Spacing.md) {
            Text(title)
                .font(DesignBook.Font.title2)
                .foregroundStyle(DesignBook.Color.Text.primary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    var titleColor: Color {
        record.isTie ? DesignBook.Color.Text.primary : DesignBook.Color.teamText(for: record.resultColor)
    }

    /// The leaders' colours, with gold for the trophy.
    var confettiPalette: [Color] {
        record.winners.map(\.color.color) + [ConfettiView.defaultPalette[0]]
    }
}

// MARK: - Reveal
private extension GameFinale {
    static var podiumPlaces: Int { 3 }

    var isInstant: Bool {
        #if DEBUG
        reduceMotion || UITestConfiguration.disablesAnimations
        #else
        reduceMotion
        #endif
    }

    func reveal() async {
        guard !isRevealed else { return }
        if !isInstant {
            guard await pause(DesignBook.Motion.winnerSuspense) else { return }
            for _ in 0..<min(Self.podiumPlaces, record.teams.count) {
                withAnimation(DesignBook.Motion.podiumRise) { risen += 1 }
                guard await pause(DesignBook.Motion.podiumStagger) else { return }
            }
        }
        risen = Self.podiumPlaces
        withAnimation(isInstant ? nil : DesignBook.Motion.reveal) { isRevealed = true }
        SoundPlayer.shared.play(.win)
        announceResult()
        guard await pause(.milliseconds(420)) else { return }
        isArmed = true
    }

    /// `false` when the screen went away mid-reveal.
    func pause(_ duration: Duration) async -> Bool {
        (try? await Task.sleep(for: duration)) != nil
    }

    /// Says who won, since the result is the change a VoiceOver user waits
    /// for (constitution article 18).
    func announceResult() {
        let message = record.isTie
            ? localized("game.results.tieAnnouncement")
            : localized("game.results.winnerAnnouncement \(record.leadersTitle(locale: locale))")
        AccessibilityNotification.Announcement(message).post()
    }
}
