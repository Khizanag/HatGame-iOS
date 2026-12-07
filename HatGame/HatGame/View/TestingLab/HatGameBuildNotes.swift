#if DEBUG
import Navigation
import SwiftUI
import TestingLab

/// The changes to try in this build, newest first. Rewrite it for every build
/// handed over for testing, so it lists only what that build adds. English
/// only: the lab is for whoever tests the build.
struct HatGameBuildNotes {
    let routes: LabRoutes

    var current: [BuildNote] {
        [roundIntro, countdown, deck, turnResults, finale, sounds]
    }
}

// MARK: - Notes
private extension HatGameBuildNotes {
    static let commit = "pending"

    var roundIntro: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("Every round opens on its intro"),
            howToTest: lab("""
                Start a Quick Game: round 1 opens on its own screen with the round's number, its name, its rule, \
                what may and may not be said, the hat, and who starts. Rounds 2 and 3 add the standings and any \
                time carried over. Start Round goes to Next Team, which now names who gets the phone.
                """),
            systemImage: "flag.checkered",
            color: .indigo
        ) { routes.quickGame() }
    }

    var countdown: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("3, 2, 1, Go before each turn"),
            howToTest: lab("""
                Tap Start Turn on Next Team: a countdown in the team's colour runs before the clock starts, with \
                a beep on each number. Tap anywhere to skip it. With Reduce Motion on, the numbers change without \
                motion. Leaving the app mid-countdown returns to Next Team.
                """),
            systemImage: "timer",
            color: .orange
        ) { routes.quickGame() }
    }

    var deck: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("Words are cards you throw"),
            howToTest: lab("""
                In a turn, drag the card right for Got It or left for Skip, or use the buttons or the → and ← \
                keys. The card flies off stamped, the next rises from the hat, and the score pops +1. A drag \
                that's too short settles back. With skipping off, a left drag resists. The timer turns amber at \
                10 seconds and ticks through the last 5. Try online play too: the same deck runs there.
                """),
            systemImage: "rectangle.stack",
            color: .green
        ) { routes.quickGame() }
    }

    var turnResults: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("Turn results tell the story"),
            howToTest: lab("""
                After a turn: how it ended, the points counting up, the words popping in, the race with what \
                the turn added, and Up Next naming the next team and explainer. Emptying the hat throws \
                confetti; the last turn's button reads See Results. Online turn and round results use the same \
                standings.
                """),
            systemImage: "chart.bar.fill",
            color: .teal
        ) { routes.quickGameTurnResults() }
    }

    var finale: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("The game ends on a podium"),
            howToTest: lab("""
                Finish a game: "And the winner is…", the podium rises third place first, then the winner in \
                their colour with confetti and a fanfare, the highlights, and every round's points. Play Again \
                and New Words wake up after the reveal. A tie crowns both teams. Online and nearby games end \
                the same way. The standings button mid-game now shows the race and the rounds.
                """),
            systemImage: "trophy.fill",
            color: .yellow
        ) { routes.quickGameFinale() }
    }

    var sounds: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("Game sounds"),
            howToTest: lab("""
                With the ringer on: the countdown, Go, each guessed and skipped word, the last seconds, time's \
                up, a round emptied, and the win all have a sound. Settings ▸ Defaults ▸ Game Sounds turns \
                them all off. Setup screens now show Step 1 of 4 to Step 4 of 4 under their titles.
                """),
            systemImage: "speaker.wave.2.fill",
            color: .pink
        ) { routes.quickGame() }
    }
}

// MARK: - Text
/// The lab's words as they are, kept out of the String Catalog: a literal
/// resource would be extracted and wait for a Georgian translation nobody reads.
func lab(_ text: String) -> LocalizedStringResource {
    LocalizedStringResource(String.LocalizationValue(text))
}
#endif
