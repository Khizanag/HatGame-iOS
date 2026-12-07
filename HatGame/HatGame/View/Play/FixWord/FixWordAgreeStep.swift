//
//  FixWordAgreeStep.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The first step of changing a word: why a word may change, who wrote it
/// (and so who will change it), and everyone's agreement to go ahead. The
/// word itself stays hidden, since the guessers can see the screen.
struct FixWordAgreeStep: View {
    let author: (player: Player, team: Team)?
    /// The author is the explainer already holding the phone.
    let isAuthorExplaining: Bool
    let onAgree: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: DesignBook.Spacing.xl) {
                hero
                authorCard
            }
            .paddingHorizontalDefault()
            .padding(.vertical, DesignBook.Spacing.lg)
        }
        .actionBar {
            PrimaryButton(title: localized("fixWord.agree.button"), icon: "hand.thumbsup.fill", action: onAgree)
                .accessibilityHint(Text(localized("fixWord.agree.hint")))
                .accessibilityIdentifier("fixWord.agree")
                .paddingHorizontalDefault()
        }
    }
}

// MARK: - Composition
private extension FixWordAgreeStep {
    var hero: some View {
        VStack(spacing: DesignBook.Spacing.md) {
            ZStack {
                HeroGlow(.setup)
                Circle()
                    .fill(DesignBook.Gradient.primary)
                    .frame(width: DesignBook.Size.heroDiscCompact, height: DesignBook.Size.heroDiscCompact)
                    .shadow(.medium)
                Image(systemName: "pencil.line")
                    .font(DesignBook.IconFont.hero)
                    .foregroundStyle(DesignBook.Color.onGradient)
            }
            .accessibilityHidden(true)
            .decorativeHeroSizing()

            Text(localized("fixWord.agree.title"))
                .font(DesignBook.Font.displaySmall)
                .foregroundStyle(DesignBook.Color.Text.primary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(localized("fixWord.agree.message"))
                .font(DesignBook.Font.body)
                .foregroundStyle(DesignBook.Color.Text.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    var authorCard: some View {
        GameCard {
            HStack(spacing: DesignBook.Spacing.md) {
                emblem
                VStack(alignment: .leading, spacing: DesignBook.Spacing.xxs) {
                    Text(localized("fixWord.author.eyebrow"))
                        .font(DesignBook.Font.caption1Semibold)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .eyebrowUppercase()
                        .tracking(1.2)
                    Text(authorName)
                        .font(DesignBook.Font.title3)
                        .foregroundStyle(authorColor)
                    Text(authorDetail)
                        .font(DesignBook.Font.subheadline)
                        .foregroundStyle(DesignBook.Color.Text.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("fixWord.author")
    }

    @ViewBuilder
    var emblem: some View {
        if let author {
            TeamEmblem(
                name: author.player.name,
                color: author.team.color,
                diameter: DesignBook.Size.rowEmblem,
                font: DesignBook.Font.title1
            )
        } else {
            Image(systemName: "books.vertical.fill")
                .font(DesignBook.IconFont.medium)
                .foregroundStyle(DesignBook.Color.Text.secondary)
                .frame(width: DesignBook.Size.rowEmblem, height: DesignBook.Size.rowEmblem)
                .background(DesignBook.Color.Background.secondary, in: .circle)
                .accessibilityHidden(true)
        }
    }

    var authorName: String {
        author?.player.name ?? localized("fixWord.author.wordList")
    }

    var authorColor: Color {
        author.map { DesignBook.Color.teamText(for: $0.team.color) } ?? DesignBook.Color.Text.primary
    }

    var authorDetail: String {
        guard let author else { return localized("fixWord.author.wordList.detail") }
        return isAuthorExplaining
            ? localized("fixWord.author.explaining")
            : localized("fixWord.author.passTo \(author.player.name)")
    }
}
