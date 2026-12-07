//
//  RaceStandings.swift
//  HatGame
//

import DesignBook
import SwiftUI

/// The race at a glance: every team's total, best first, each with a bar for
/// its share of the leader's points and a crown on whoever leads. The team
/// that just played shows what its turn added. One component for every
/// screen between turns, on every device (constitution article 30).
struct RaceStandings: View {
    let entries: [Entry]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasGrown = false

    private var ranked: [Entry] {
        entries.enumerated()
            .sorted { lhs, rhs in
                lhs.element.total == rhs.element.total ? lhs.offset < rhs.offset : lhs.element.total > rhs.element.total
            }
            .map(\.element)
    }

    private var leadingTotal: Int { ranked.first?.total ?? 0 }

    init(entries: [Entry]) {
        self.entries = entries
    }

    var body: some View {
        GameCard {
            VStack(spacing: DesignBook.Spacing.md) {
                ForEach(ranked) { entry in
                    row(for: entry)
                }
            }
        }
        .task {
            guard !hasGrown else { return }
            withAnimation(reduceMotion ? nil : DesignBook.Motion.standingsGrow) {
                hasGrown = true
            }
        }
    }
}

// MARK: - Rows
private extension RaceStandings {
    func row(for entry: Entry) -> some View {
        let isLeading = leadingTotal > 0 && entry.total == leadingTotal
        return VStack(alignment: .leading, spacing: DesignBook.Spacing.xs) {
            HStack(alignment: .firstTextBaseline, spacing: DesignBook.Spacing.sm) {
                Image(systemName: isLeading ? "crown.fill" : "circle.fill")
                    .font(isLeading ? DesignBook.Font.subheadlineSemibold : DesignBook.Font.caption2)
                    .foregroundStyle(isLeading ? DesignBook.Color.Status.warning : entry.color)
                    .frame(width: DesignBook.Size.iconSize)
                    .accessibilityHidden(true)
                Text(entry.name)
                    .font(entry.isHighlighted ? DesignBook.Font.bodySemibold : DesignBook.Font.body)
                    .foregroundStyle(DesignBook.Color.teamText(for: entry.color))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: DesignBook.Spacing.sm)
                if let gained = entry.gained, gained != 0 {
                    gainedBadge(gained)
                }
                AnimatedScoreText(
                    value: entry.total,
                    font: DesignBook.Font.title3,
                    color: DesignBook.Color.Text.primary,
                    duration: DesignBook.Motion.scoreCountShort
                )
            }
            bar(for: entry)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityLabel(for: entry, isLeading: isLeading)))
    }

    func gainedBadge(_ gained: Int) -> some View {
        Text(verbatim: gained > 0 ? "+\(gained)" : "\u{2212}\(abs(gained))")
            .font(DesignBook.Font.subheadlineSemibold)
            .monospacedDigit()
            .foregroundStyle(gained > 0 ? DesignBook.Color.Status.success : DesignBook.Color.Status.warning)
            .padding(.horizontal, DesignBook.Spacing.sm)
            .padding(.vertical, DesignBook.Spacing.xxs)
            .background(
                (gained > 0 ? DesignBook.Color.Status.success : DesignBook.Color.Status.warning)
                    .opacity(DesignBook.Opacity.light),
                in: .capsule
            )
            .scaleEffect(hasGrown ? 1 : 0.4)
            .opacity(hasGrown ? 1 : 0)
    }

    func bar(for entry: Entry) -> some View {
        let share = leadingTotal > 0 ? max(0, Double(entry.total)) / Double(leadingTotal) : 0
        return Capsule()
            .fill(DesignBook.Color.Text.tertiary.opacity(DesignBook.Opacity.light))
            .frame(height: DesignBook.Size.standingsBarHeight)
            .overlay(alignment: .leading) {
                GeometryReader { geometry in
                    Capsule()
                        .fill(entry.color)
                        .frame(width: geometry.size.width * (hasGrown ? share : 0))
                }
            }
            .clipShape(.capsule)
            .accessibilityHidden(true)
    }

    func accessibilityLabel(for entry: Entry, isLeading: Bool) -> String {
        var parts = [entry.name, localized("standings.points \(entry.total)")]
        if let gained = entry.gained, gained != 0 {
            parts.append(localized("standings.gained \(gained)"))
        }
        if isLeading {
            parts.append(localized("standings.leading"))
        }
        return parts.joined(separator: ", ")
    }
}

// MARK: - Entry
extension RaceStandings {
    struct Entry: Identifiable {
        let id: String
        let name: String
        let color: Color
        let total: Int
        /// What the turn just played added; shown on that team only.
        var gained: Int?
        var isHighlighted = false
    }
}

// MARK: - From a single-device game
extension RaceStandings {
    /// Every team's total from `scoreboard`, with `gained` shown on the team
    /// that just played.
    init(scoreboard: Scoreboard, playedTeamId: Team.ID? = nil, gained: Int? = nil) {
        self.init(entries: scoreboard.teams.map { team in
            Entry(
                id: team.id.uuidString,
                name: team.name,
                color: team.color,
                total: scoreboard.totalScore(for: team),
                gained: team.id == playedTeamId ? gained : nil,
                isHighlighted: team.id == playedTeamId
            )
        })
    }
}

#Preview {
    RaceStandings(entries: [
        .init(id: "a", name: "Night Owls", color: .blue, total: 24, gained: 5, isHighlighted: true),
        .init(id: "b", name: "Hat Tricks", color: .orange, total: 19),
        .init(id: "c", name: "Quiet Ones", color: .green, total: 7),
    ])
    .padding()
    .background(DesignBook.Color.Background.primary)
}
