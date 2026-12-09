//
//  ColorPickerViewTests.swift
//  ThemedControlsTests
//
//  The colour picker: presses map to the colour, the text keeps the literal's notation,
//  the header cycles and resets, a typed colour is taken, and onChange fires only on change.
//
//  Created by David Sherlock on 12/9/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import TextOps
@testable import ThemedControls

@MainActor
final class ColorPickerViewTests: XCTestCase {
    private func picker(_ literal: String) -> (ColorPickerView, Box) {
        let (c, n) = CSSColorParser.parse(literal)!
        let v = ColorPickerView(color: c, notation: n)
        let box = Box()
        v.onChange = { box.texts.append($0) }
        return (v, box)
    }

    final class Box { var texts: [String] = [] }

    func testOpensOnTheLiteralWithoutReportingAChange() {
        let (v, box) = picker("rgba(198, 34, 34, 0.5)")
        XCTAssertEqual(v.text, "rgba(198, 34, 34, 0.5)")
        XCTAssertFalse(v.hasChanged)
        XCTAssertEqual(box.texts, [])
    }

    func testSquarePressSetsSaturationAndValueInTheLiteralsNotation() {
        let (v, box) = picker("#808080")
        let r = v.squareRect
        // Top right corner of the square: full saturation and value at the kept hue (0, red).
        v.press(at: NSPoint(x: r.maxX, y: r.minY))
        XCTAssertEqual(v.text, "#ff0000")
        // Bottom: black whatever the saturation.
        v.press(at: NSPoint(x: r.midX, y: r.maxY))
        XCTAssertEqual(v.text, "#000000")
        XCTAssertEqual(box.texts, ["#ff0000", "#000000"])
        XCTAssertTrue(v.hasChanged)
    }

    func testHueAndAlphaStrips() {
        let (v, _) = picker("hsl(0, 100%, 50%)")
        let h = v.hueRect
        v.press(at: NSPoint(x: h.midX, y: h.minY + h.height / 3))  // a third of the way: 120°
        XCTAssertEqual(v.text, "hsl(120, 100%, 50%)")
        let a = v.alphaRect
        v.press(at: NSPoint(x: a.midX, y: a.midY))  // half way down: alpha 0.5
        XCTAssertEqual(v.text, "hsla(120, 100%, 50%, 0.5)")
    }

    func testAPressOutsideTheBodyChangesNothing() {
        let (v, box) = picker("#abc")
        v.press(at: NSPoint(x: 1, y: 1))
        v.setAlpha(1)  // already opaque: the same text, so no change is reported
        XCTAssertEqual(box.texts, [])
        XCTAssertEqual(v.text, "#abc")
    }

    func testAGreyKeepsTheHueWhileTheSquareIsDragged() {
        let (v, _) = picker("hsl(200, 100%, 50%)")
        let r = v.squareRect
        v.press(at: NSPoint(x: r.minX, y: r.minY))  // saturation 0: white
        v.press(at: NSPoint(x: r.maxX, y: r.minY))  // back to full saturation
        XCTAssertEqual(v.text, "hsl(200, 100%, 50%)")
    }

    func testHeaderCyclesAndResets() {
        let (v, box) = picker("#c62222")
        v.cycleNotation()
        XCTAssertEqual(v.text, "rgb(198, 34, 34)")
        v.cycleNotation()
        XCTAssertEqual(v.text, "hsl(0, 70.7%, 45.5%)")
        v.setAlpha(0.5)
        v.resetToOriginal()
        XCTAssertEqual(v.text, "#c62222")
        XCTAssertFalse(v.hasChanged)
        XCTAssertEqual(box.texts.last, "#c62222")
    }

    func testTypedColourIsTakenInItsOwnNotation() {
        let (v, box) = picker("#fff")
        XCTAssertFalse(v.apply(typed: "not a colour"))
        XCTAssertEqual(box.texts, [])
        XCTAssertTrue(v.apply(typed: "rgb(0 0 255 / 50%)"))
        XCTAssertEqual(v.text, "rgb(0 0 255 / 50%)")
        XCTAssertEqual(v.color.bytes.blue, 255)
    }
}
