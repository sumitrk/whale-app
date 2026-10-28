import XCTest
@testable import Whale

final class MarkdownBlockTests: XCTestCase {
    func testReadsTheBlocksSummariesComeBackIn() {
        let blocks = MarkdownBlock.parse("""
        ## Decisions
        - Ship on **Friday**
          - Design signs off first
        1. Jay writes the email

        Plain closing line
        """)
        XCTAssertEqual(blocks.map(\.kind), [
            .heading(level: 2),
            .bullet(depth: 0),
            .bullet(depth: 1),
            .numbered(marker: "1.", depth: 0),
            .paragraph,
        ])
        XCTAssertEqual(blocks[1].text, "Ship on **Friday**")
    }
}
