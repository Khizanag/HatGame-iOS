//
//  FixWordHandOffStep.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// Passing the phone to the word's author, drawn like Next Team's hand-off
/// so it reads the same: the person in their team's colour, and a button
/// only they should press.
struct FixWordHandOffStep: View {
    let player: Player
    let team: Team
    let onReady: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.md) {
                ZStack {
                    HeroGlow(.team, fill: team.color, opacity: DesignBook.Opacity.light)
                    TeamEmblem(name: player.name, color: team.color)
                }
                .accessibilityHidden(true)
                .decorativeHeroSizing()

                VStack(spacing: DesignBook.Spacing.xxs) {
                    Text(localized("game.nextTeam.passTo"))
                        .font(DesignBook.Font.subheadlineSemibold)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .eyebrowUppercase()
                        .tracking(1.4)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(player.name)
                        .font(DesignBook.Font.displayLarge)
                        .foregroundStyle(DesignBook.Color.teamText(for: team.color))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(localized("fixWord.handOff.message \(player.name)"))
                        .font(DesignBook.Font.title3)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("fixWord.handOff")
            }
            .frame(maxWidth: .infinity)
            .paddingHorizontalDefault()
            .padding(.top, DesignBook.Spacing.xl)
        }
        .actionBar {
            PrimaryButton(
                title: localized("fixWord.handOff.ready \(player.name)"),
                icon: "hand.raised.fill",
                action: onReady
            )
            .accessibilityIdentifier("fixWord.ready")
            .paddingHorizontalDefault()
        }
    }
}
