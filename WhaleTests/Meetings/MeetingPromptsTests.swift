import XCTest
@testable import Whale

final class MeetingPromptsTests: XCTestCase {
    func testTitleLineIsTakenOffTheNotes() {
        let split = MeetingPrompts.splitTitle(from: "Title: **Recruit page review**\n\n## Decisions\n- Ship Friday")
        XCTAssertEqual(split.title, "Recruit page review")
        XCTAssertEqual(split.notes, "## Decisions\n- Ship Friday")

        let untouched = MeetingPrompts.splitTitle(from: "## Decisions\n- Title: keep this")
        XCTAssertNil(untouched.title)
        XCTAssertEqual(untouched.notes, "## Decisions\n- Title: keep this")
    }

    func testOnlyUnnamedMeetingsAskForATitle() {
        let template = SummaryTemplate.defaults[0]
        let named = Meeting(title: "Design sync")
        let unnamed = Meeting(title: "Untitled meeting", hasPlaceholderTitle: true)
        XCTAssertFalse(MeetingPrompts.summaryPrompt(meeting: named, transcript: MeetingTranscript(), template: template).contains("Title: "))
        XCTAssertTrue(MeetingPrompts.summaryPrompt(meeting: unnamed, transcript: MeetingTranscript(), template: template).contains("Title: "))
    }
}
