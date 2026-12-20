//
//  TwoLineRowCellTests.swift
//  ThemedControlsTests
//
//  The two-line list row: its lines inside its height, clear of its control, dimmed, and one line from several.
//
//  Created by David Sherlock on 12/20/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import XCTest
@testable import ThemedControls

@MainActor final class TwoLineRowCellTests: XCTestCase {
    private func laidOut(_ cell: TwoLineRowCell, width: CGFloat = 240) -> TwoLineRowCell {
        cell.frame = NSRect(x: 0, y: 0, width: width, height: TwoLineRowCell.rowHeight)
        cell.layoutSubtreeIfNeeded()
        return cell
    }

    func testTheFactsSitUnderTheTitleInsideTheRow() {
        let cell = laidOut(TwoLineRowCell(title: "Banner: a line under the name", detail: "da3312c · Ada · 28 min ago"))
        let title = cell.titleLabel.frame, detail = cell.detailLabel.frame
        XCTAssertGreaterThanOrEqual(title.minY, detail.maxY, "the title is above")
        XCTAssertGreaterThanOrEqual(detail.minY, 4, "nothing is cut at the bottom")
        XCTAssertLessThanOrEqual(title.maxY, TwoLineRowCell.rowHeight - 4)
        XCTAssertEqual(title.minX, detail.minX, accuracy: 0.5)
    }

    func testLongTextIsCutAndStaysClearOfTheControl() {
        let button = NSButton(title: "x", target: nil, action: nil)
        let long = String(repeating: "a long title ", count: 40)
        let cell = laidOut(TwoLineRowCell(title: long, detail: long, accessory: button))
        XCTAssertLessThanOrEqual(cell.titleLabel.frame.maxX, button.frame.minX)
        XCTAssertLessThanOrEqual(cell.detailLabel.frame.maxX, button.frame.minX)
        XCTAssertLessThanOrEqual(button.frame.maxX, 240)
        XCTAssertGreaterThan(cell.titleLabel.frame.width, 150)
        let plain = laidOut(TwoLineRowCell(title: long, detail: long))
        XCTAssertLessThanOrEqual(plain.titleLabel.frame.maxX, 240)
    }

    func testADimmedTitleStandsBackAndTheFactsAlwaysDo() {
        let plain = TwoLineRowCell(title: "a", detail: "b", color: .red)
        let dimmed = TwoLineRowCell(title: "a", detail: "b", color: .red, dimmed: true)
        XCTAssertEqual(plain.titleLabel.textColor, .red)
        XCTAssertEqual(plain.detailLabel.textColor?.alphaComponent ?? 1, TwoLineRowCell.detailOpacity, accuracy: 0.01)
        XCTAssertEqual(dimmed.titleLabel.textColor?.alphaComponent ?? 1, TwoLineRowCell.dimmedOpacity, accuracy: 0.01)
    }

    func testSeveralLinesReadAsOne() {
        XCTAssertEqual(TwoLineRowCell.oneLine("  fix this\n\n\tand that \r\nplease"), "fix this and that please")
        XCTAssertEqual(TwoLineRowCell.oneLine("\n"), "")
    }

    func testASymbolAtTheRightKeepsItsOwnWidth() {
        let symbol = NSImageView(image: NSImage(systemSymbolName: "cpu", accessibilityDescription: nil)!)
        let cell = laidOut(TwoLineRowCell(title: String(repeating: "a long title ", count: 40), detail: "b", accessory: symbol))
        XCTAssertLessThan(symbol.frame.width, 30)
        XCTAssertGreaterThan(cell.titleLabel.frame.width, 180, "the title gets the rest")
    }

    func testAHostsOwnLabelTakesTheFactsPlaceWithItsColours() {
        let facts = NSTextField(labelWithString: "")
        facts.attributedStringValue = NSAttributedString(string: "3 files", attributes: [.foregroundColor: NSColor.red])
        let own = laidOut(TwoLineRowCell(title: "a", color: .blue, detailLabel: facts))
        let plain = laidOut(TwoLineRowCell(title: "a", detail: "3 files"))
        XCTAssertTrue(own.detailLabel === facts && facts.superview === own)
        XCTAssertEqual(facts.frame.minX, plain.detailLabel.frame.minX)
        XCTAssertEqual(facts.attributedStringValue.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor, .red)
    }
}
