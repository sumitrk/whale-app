import XCTest
@testable import Whale

final class MeetingLinkParserTests: XCTestCase {
    func testFindsCallLinksInCalendarNotes() {
        let notes = """
        Join with Google Meet: https://meet.google.com/abc-defg-hij
        Or dial: (US) +1 555-0100
        """
        let link = MeetingLinkParser.link(in: [nil, "Room 4", notes])
        XCTAssertEqual(link?.service, .googleMeet)
        XCTAssertEqual(link?.meetCode, "abc-defg-hij")

        XCTAssertEqual(MeetingLinkParser.link(in: ["https://acme.zoom.us/j/123456789?pwd=abc"])?.service, .zoom)
        XCTAssertNil(MeetingLinkParser.link(in: ["Lunch at noon", nil]))
    }
}
