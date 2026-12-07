//
//  ResultsPodium.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The top three teams on a podium: the winner in the middle and highest,
/// each step in its team's colour with its place on it. Steps rise out of
/// the floor lowest place first as `risen` counts up; tied teams share a
/// place and a height. The scoreboard below says the same in words, so the
/// podium keeps its shape at accessibility sizes.
struct ResultsPodium: View {
    let record: GameRecord
    /// How many steps are up, counted from the lowest place.
    let risen: Int

    private var places: [GameRecord.TeamResult] { Array(record.ranking.prefix(3)) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: DesignBook.Spacing.sm) {
                ForEach(displayOrder, id: \.self) { index in
                    column(for: places[index], at: index)
                }
            }
            .padding(.top, DesignBook.Spacing.xl)
            .clipped()
            Capsule()
                .fill(DesignBook.Color.Text.tertiary.opacity(DesignBook.Opacity.medium))
                .frame(height: DesignBook.Size.strokeThick)
        }
        .frame(maxWidth: .infinity)
        .decorativeHeroSizing()
        // A picture of the result; VoiceOver reads it as one.
        .accessibilityRepresentation {
            Image(systemName: "trophy.fill")
                .accessibilityLabel(Text(accessibilityLabel))
                .accessibilityIdentifier("results.podium")
        }
    }
}

// MARK: - Layout
private extension ResultsPodium {
    /// Second on the left, first in the middle, third on the right.
    var displayOrder: [Int] {
        switch places.count {
        case 3: [1, 0, 2]
        case 2: [1, 0]
        default: Array(places.indices)
        }
    }

    func isUp(_ index: Int) -> Bool {
        index >= places.count - risen
    }

    func height(for rank: Int) -> CGFloat {
        switch rank {
        case 1: DesignBook.Size.podiumFirst
        case 2: DesignBook.Size.podiumSecond
        default: DesignBook.Size.podiumThird
        }
    }
}

// MARK: - Columns
private extension ResultsPodium {
    func column(for team: GameRecord.TeamResult, at index: Int) -> some View {
        let rank = record.rank(of: team)
        let isUp = isUp(index)
        let fill = DesignBook.Color.opaque(team.color.color)
        return VStack(spacing: DesignBook.Spacing.xs) {
            emblem(for: team, rank: rank, fill: fill)
            Text(team.name)
                .font(DesignBook.Font.subheadlineSemibold)
                .foregroundStyle(DesignBook.Color.teamText(for: team.color.color))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            AnimatedScoreText(
                value: isUp ? team.total : 0,
                font: DesignBook.Font.title2,
                color: DesignBook.Color.Text.primary,
                duration: DesignBook.Motion.scoreCountShort
            )
            step(rank: rank, fill: fill)
        }
        .frame(maxWidth: .infinity)
        .offset(y: isUp ? 0 : height(for: rank) + DesignBook.Size.podiumEmblem * 2)
    }

    func emblem(for team: GameRecord.TeamResult, rank: Int, fill: Color) -> some View {
        ZStack {
            Circle()
                .fill(fill)
                .frame(width: DesignBook.Size.podiumEmblem, height: DesignBook.Size.podiumEmblem)
                .shadow(.medium)
            Text(verbatim: team.name.first.map { String($0).uppercased() } ?? "")
                .font(DesignBook.Font.title1)
                .foregroundStyle(DesignBook.Color.onAccent(for: fill))
        }
        .overlay(alignment: .top) {
            if rank == 1 {
                Image(systemName: "crown.fill")
                    .font(DesignBook.IconFont.small)
                    .foregroundStyle(DesignBook.Color.Status.warning)
                    .offset(y: -DesignBook.Spacing.lg)
            }
        }
    }

    func step(rank: Int, fill: Color) -> some View {
        UnevenRoundedRectangle(
            topLeadingRadius: DesignBook.Size.smallCardCornerRadius,
            topTrailingRadius: DesignBook.Size.smallCardCornerRadius,
            style: .continuous
        )
        .fill(fill)
        .frame(height: height(for: rank))
        .overlay(alignment: .top) {
            Text(verbatim: "\(rank)")
                .font(DesignBook.Font.displaySmall)
                .monospacedDigit()
                .foregroundStyle(DesignBook.Color.onAccent(for: fill))
                .padding(.top, DesignBook.Spacing.sm)
        }
    }
}

// MARK: - Accessibility
private extension ResultsPodium {
    var accessibilityLabel: String {
        places
            .map { team in
                [
                    localized("podium.place \(record.rank(of: team))"),
                    team.name,
                    localized("standings.points \(team.total)"),
                ]
                .joined(separator: ", ")
            }
            .joined(separator: "; ")
    }
}
