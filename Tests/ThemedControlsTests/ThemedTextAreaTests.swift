//
//  ThemedTextAreaTests.swift
//  ThemedControlsTests
//
//  A message box of several lines: empty to start, its placeholder while empty, taller as lines are added up
//  to its limit, Return to the host and Shift-Return a new line.
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import ThemedControls

@MainActor
final class ThemedTextAreaTests: XCTestCase {
    private func box() -> ThemedTextArea {
        let area = ThemedTextArea(frame: NSRect(x: 0, y: 0, width: 300, height: 80))
        area.layoutSubtreeIfNeeded()
        return area
    }

    func testItStartsEmptyAndAtItsMinimumLines() {
        let area = box()
        area.placeholderString = "Message"
        XCTAssertEqual(area.string, "")
        let one = area.intrinsicContentSize.height
        area.minimumLines = 1
        XCTAssertGreaterThan(one, area.intrinsicContentSize.height + 20, "three lines tall to start, not one")
    }

    func testItGrowsWithItsLinesUpToItsLimit() {
        let area = box()
        let start = area.intrinsicContentSize.height
        area.string = (1...5).map { "line \($0)" }.joined(separator: "\n")
        let five = area.intrinsicContentSize.height
        area.string = (1...40).map { "line \($0)" }.joined(separator: "\n")
        let forty = area.intrinsicContentSize.height
        area.maximumLines = 30
        XCTAssertGreaterThan(five, start + 20)
        XCTAssertGreaterThan(forty, five + 20)
        XCTAssertGreaterThan(area.intrinsicContentSize.height, forty + 100, "eight lines at most, then it scrolls")
    }

    func testReturnGoesToTheHostAndOptionReturnStartsALine() {
        let area = box()
        var returned = 0
        area.onReturn = { returned += 1 }
        let tv = area.textViewForTesting
        tv.insertText("hello", replacementRange: NSRange(location: 0, length: 0))
        tv.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        tv.doCommand(by: #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)))
        XCTAssertEqual(returned, 1)
        XCTAssertEqual(area.string, "hello\n")
    }
}
