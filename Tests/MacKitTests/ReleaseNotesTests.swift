import MacKit
import Testing

struct ReleaseNotesTests {
    @Test func eachBulletIsOneItemWithItsWrappedLines() {
        let notes = """
            A new look.

            - The window is glass, and
              floats.
            - Swipe to go back.

            Your settings stay.
            """
        #expect(ReleaseNotes.items(in: notes) == ["The window is glass, and floats.", "Swipe to go back."])
    }
}
