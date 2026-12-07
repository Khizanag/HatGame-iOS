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
        [changeWord, authorHandOff, changeSound]
    }
}

// MARK: - Notes
private extension HatGameBuildNotes {
    static let commit = "pending"

    var changeWord: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("Change the word on a paused card"),
            howToTest: lab("""
                Start a Quick Game, start the turn, and pause it. The pause screen has Change Word under \
                Continue. It opens a sheet asking the table to agree, naming who wrote the word without \
                showing it. Everyone Agrees goes on; Close backs out. After saving, the pause screen notes the \
                change and Continue resumes on the new word.
                """),
            systemImage: "pencil.line",
            color: .indigo
        ) { routes.quickGame() }
    }

    var authorHandOff: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("The word's author changes it"),
            howToTest: lab("""
                In the Quick Game, Ann explains; apple was written by Cat and river by Ben. After Everyone \
                Agrees, the sheet asks to pass the phone to the author in their team's colour, then shows the \
                word with a field to change it. Try a blank word, the same word, or the other word: Save refuses \
                and says why. A picked word from the list goes straight to the explainer. Closing with changes \
                asks before discarding them.
                """),
            systemImage: "person.crop.circle.badge.checkmark",
            color: .teal
        ) { routes.quickGame() }
    }

    var changeSound: BuildNote {
        BuildNote(
            commit: Self.commit,
            title: lab("A chime for a changed word"),
            howToTest: lab("""
                With the ringer on and Game Sounds on, saving a changed word plays a rising chime. A refused \
                Save plays nothing and buzzes. Next Team's emblem now shows the explainer's initial in the \
                team's colour.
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
