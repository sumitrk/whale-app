import XCTest
@testable import Whale

@MainActor
final class TranscriptTextTests: XCTestCase {
    func testCopiesAsSpeakerTurnsWithTheLiveGuessLast() {
        let text = TranscriptText.make(
            lines: [
                TranscriptLine(track: .system, start: 2, end: 4, text: "First point."),
                TranscriptLine(track: .system, start: 5, end: 7, text: "Second point."),
                TranscriptLine(track: .microphone, start: 30, end: 31, text: "Yeah."),
            ],
            tentative: [TentativeLine(track: .system, start: 32, text: "Post launch")]
        )
        XCTAssertEqual(text.string, """
        Them  0:02
        First point.
        Second point.
        Me  0:30
        Yeah.
        Them
        Post launch
        """)
    }

    func testSummaryCopiesWithItsMarks() {
        let text = MarkdownAttributedText.make("## Decisions\n- Ship on **Friday**")
        XCTAssertEqual(text.string, "\t#\tDecisions\n\t•\tShip on Friday")
    }
}
