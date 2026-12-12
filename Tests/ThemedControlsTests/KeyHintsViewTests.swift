//
//  KeyHintsViewTests.swift
//  ThemedControlsTests
//
//  Tests for the keyboard hints row: each key in its own box, whole hints dropped from the end, the right edge,
//  the palette's colours.
//
//  Created by David Sherlock on 12/13/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest

@testable import ThemedControls

@MainActor
final class KeyHintsViewTests: XCTestCase {
    private struct Palette: ControlPalette {
        var accent: NSColor { .systemPink }
        var isDark: Bool { true }
        var foreground: NSColor { .white }
        var selection: NSColor { .blue }
        var sidebarBackground: NSColor { .black }
        var sidebarText: NSColor { .yellow }
        var statusText: NSColor { .gray }
        var border: NSColor { .gray }
        var rowSeparator: NSColor { .green }
        var mutedText: NSColor { .orange }
        var statusBackground: NSColor { .black }
        var smallFont: NSFont { .systemFont(ofSize: 9) }
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { NSColor(white: dark, alpha: 1) }
    }

    private let hints = [
        KeyHint(keys: ["↑", "↓"], label: "Navigate"), KeyHint(keys: ["↩"], label: "Open"), KeyHint(keys: ["esc"], label: "Close"),
    ]

    override func setUp() {
        super.setUp()
        ThemedControls.palette = Palette()
    }
    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    func testEachKeyIsItsOwnBoxBeforeItsLabel() {
        let view = KeyHintsView()
        view.hints = hints
        let placed = view.place(hints)
        XCTAssertEqual(placed.map(\.keys.count), [2, 1, 1])
        for p in placed {
            for (a, b) in zip(p.keys, p.keys.dropFirst()) { XCTAssertGreaterThan(b.minX, a.maxX, "keys apart") }
            XCTAssertGreaterThan(p.label.minX, p.keys.last!.maxX, "the label after its keys")
            XCTAssertTrue(p.keys.allSatisfy { $0.width >= $0.height }, "a key box is never narrower than tall")
        }
        XCTAssertGreaterThan(placed[1].keys[0].minX, placed[0].label.maxX + 10, "hints are spaced apart")
        XCTAssertGreaterThan(placed[2].keys[0].width, placed[1].keys[0].width, "a longer key is a wider box")
        XCTAssertEqual(view.intrinsicContentSize.width, placed.last!.maxX)
    }

    func testHintsThatDoNotFitAreDroppedWholeFromTheEnd() {
        let view = KeyHintsView()
        view.hints = hints
        let full = view.place(hints)
        XCTAssertEqual(view.shownCount(in: full[2].maxX), 3)
        XCTAssertEqual(view.shownCount(in: full[2].maxX - 4), 2, "the last hint goes whole")
        XCTAssertEqual(view.shownCount(in: full[1].maxX), 2)
        XCTAssertEqual(view.shownCount(in: full[0].maxX - 1), 0)
    }

    func testTheRowEndsAtTheRightEdgeOrStartsAtTheLeft() {
        let view = KeyHintsView(frame: NSRect(x: 0, y: 0, width: 400, height: 22))
        view.hints = hints
        XCTAssertEqual(view.placedInBounds().last!.maxX, 400, accuracy: 0.5)
        view.alignsRight = false
        XCTAssertEqual(view.placedInBounds().first!.keys[0].minX, 0, accuracy: 0.5)
        let mid = view.placedInBounds()[0].keys[0].midY
        XCTAssertEqual(mid, 11, accuracy: 0.5, "centred on the row")
    }

    func testColoursComeFromThePalette() {
        let c = KeyHintsView().colors
        XCTAssertEqual(c.keyEdge, .green)
        XCTAssertEqual(c.keyText, .yellow)
        XCTAssertEqual(c.label, .orange)
        XCTAssertEqual(c.keyFill, NSColor(white: 0.12, alpha: 1))
    }

    func testItDrawsKeyBoxesInTheEdgeColour() throws {
        let view = KeyHintsView(frame: NSRect(x: 0, y: 0, width: 300, height: 20))
        view.hints = [KeyHint(keys: ["↩"], label: "Open")]
        let rep = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: rep)
        let box = view.placedInBounds()[0].keys[0]
        let scale = CGFloat(rep.pixelsWide) / view.bounds.width
        // The box's left edge, half way up (the rep's rows run top down).
        let px = try XCTUnwrap(
            rep.colorAt(x: Int((box.minX + 0.5) * scale), y: Int((view.bounds.height - box.midY) * scale))?.usingColorSpace(.sRGB))
        XCTAssertGreaterThan(px.greenComponent, 0.5)
        XCTAssertLessThan(px.redComponent, 0.3)
    }
}
