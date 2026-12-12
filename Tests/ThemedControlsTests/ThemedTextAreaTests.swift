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

    func testAnAccessorySitsInsideAtTheBottomRightAndTheTextStaysClearOfIt() {
        let area = box()
        let full = area.textFrameForTesting.width
        let button = NSButton(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        button.widthAnchor.constraint(equalToConstant: 24).isActive = true
        button.heightAnchor.constraint(equalToConstant: 24).isActive = true
        area.accessoryView = button
        area.layoutSubtreeIfNeeded()
        let m = ThemedTextArea.accessoryMargin
        XCTAssertTrue(button.superview === area)
        XCTAssertEqual(button.frame.maxX, area.bounds.width - m, accuracy: 0.5)
        XCTAssertEqual(area.isFlipped ? area.bounds.height - button.frame.maxY : button.frame.minY, m, accuracy: 0.5, "at the bottom")
        XCTAssertLessThanOrEqual(area.textFrameForTesting.maxX, button.frame.minX - m + 0.5, "the text stops short of it")
        let wide = NSView()
        let width = wide.widthAnchor.constraint(equalToConstant: 30)
        width.isActive = true
        wide.heightAnchor.constraint(equalToConstant: 20).isActive = true
        area.accessoryView = wide
        width.constant = 90
        area.accessoryDidResize()
        area.layoutSubtreeIfNeeded()
        XCTAssertLessThanOrEqual(area.textFrameForTesting.maxX, wide.frame.minX - m + 0.5, "room made again when it grows")
        XCTAssertNil(button.superview, "a new accessory takes the old one's place")
        area.accessoryView = nil
        area.layoutSubtreeIfNeeded()
        XCTAssertNil(wide.superview)
        XCTAssertEqual(area.textFrameForTesting.width, full, accuracy: 0.5, "and has its width back without it")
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
