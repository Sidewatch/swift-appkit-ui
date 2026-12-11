//
//  ThemedSwitchKnobTests.swift
//  ThemedControlsTests
//
//  A switch's knob reads on its track: white off, and white on the accent unless white is lost there.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import ThemedControls

@MainActor final class ThemedSwitchKnobTests: XCTestCase {
    private struct Accented: ControlPalette {
        var accent: NSColor
        var isDark: Bool { true }
        var foreground: NSColor { .white }
        var selection: NSColor { .blue }
        var sidebarBackground: NSColor { .black }
        var sidebarText: NSColor { .gray }
        var statusText: NSColor { .gray }
        var border: NSColor { .gray }
        var rowSeparator: NSColor { .gray }
        var mutedText: NSColor { .gray }
        var statusBackground: NSColor { .black }
        var smallFont: NSFont { .systemFont(ofSize: 9) }
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { NSColor(srgbRed: 0.2, green: 0.2, blue: 0.2, alpha: 1) }
    }

    private let lime = NSColor(srgbRed: 0.8, green: 1, blue: 0, alpha: 1)
    private let blue = NSColor(srgbRed: 0.23, green: 0.62, blue: 1, alpha: 1)
    /// A mid blue (`#61AFEF`): light enough that text on it goes dark, and white still reads on it at 2.4 to 1.
    private let sky = NSColor(srgbRed: 97 / 255, green: 175 / 255, blue: 239 / 255, alpha: 1)
    private let pink = NSColor(srgbRed: 1, green: 175 / 255, blue: 197 / 255, alpha: 1)

    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    /// The luma at the middle of the knob as the switch draws it.
    private func knobLuma(_ control: ThemedSwitch) throws -> CGFloat {
        control.frame = NSRect(origin: .zero, size: control.intrinsicContentSize)
        let rep = try XCTUnwrap(control.bitmapImageRepForCachingDisplay(in: control.bounds))
        control.cacheDisplay(in: control.bounds, to: rep)
        let scale = CGFloat(rep.pixelsWide) / control.bounds.width
        let knob = control.knobRect
        let colour = try XCTUnwrap(rep.colorAt(x: Int(knob.midX * scale), y: Int(knob.midY * scale))?.usingColorSpace(.sRGB))
        return 0.2126 * colour.redComponent + 0.7152 * colour.greenComponent + 0.0722 * colour.blueComponent
    }

    private func made(on: Bool, accent: NSColor) -> ThemedSwitch {
        ThemedControls.palette = Accented(accent: accent)
        let control = ThemedSwitch()
        control.state = on ? .on : .off
        return control
    }

    func testTheKnobIsWhiteUnlessWhiteIsLostOnTheAccent() {
        let soft = NSColor.black.withAlphaComponent(0.85)
        XCTAssertEqual(made(on: true, accent: lime).knobColor, soft, "white is lost on a lime")
        XCTAssertEqual(made(on: true, accent: pink).knobColor, soft, "and on a pale pink")
        XCTAssertEqual(made(on: true, accent: blue).knobColor, .white)
        XCTAssertEqual(made(on: true, accent: sky).knobColor, .white, "a mid blue keeps the white knob a switch has")
        XCTAssertEqual(made(on: false, accent: lime).knobColor, .white, "off, the track is not the accent")
        XCTAssertEqual(made(on: false, accent: blue).knobColor, .white)
    }

    /// The knob is not text: on the mid blue a selected segment's title goes dark, and the knob does not.
    func testTheKnobDoesNotFollowTheTextOnTheAccent() {
        let control = made(on: true, accent: sky)
        XCTAssertEqual(ThemedControls.palette.onAccent, NSColor.black.withAlphaComponent(0.85))
        XCTAssertEqual(control.knobColor, .white)
        XCTAssertEqual(ThemedControls.palette.switchKnob, .white)
    }

    func testTheKnobIsDrawnInThatColour() throws {
        XCTAssertLessThan(try knobLuma(made(on: true, accent: lime)), 0.35, "a dark knob on the lime")
        XCTAssertGreaterThan(try knobLuma(made(on: true, accent: blue)), 0.9)
        XCTAssertGreaterThan(try knobLuma(made(on: true, accent: sky)), 0.9, "a white knob on the mid blue")
        XCTAssertGreaterThan(try knobLuma(made(on: false, accent: lime)), 0.9)
    }
}
