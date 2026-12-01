//
//  ThemedPillButtonTests.swift
//  ThemedControlsTests
//
//  A pill is a solid secondary button unless it is its surface's main action, which is solid in the
//  palette's button colours; a disabled pill dims.
//
//  Created by David Sherlock on 9/18/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest

@testable import ThemedControls

/// A palette whose button is green on a red accent, so the button colour can never be mistaken for it.
struct GreenButtonPalette: ControlPalette {
    var isDark: Bool { true }
    var accent: NSColor { NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1) }
    var foreground: NSColor { NSColor(srgbRed: 0.9, green: 0.9, blue: 0.9, alpha: 1) }
    var selection: NSColor { .blue }
    var sidebarBackground: NSColor { .black }
    var sidebarText: NSColor { .gray }
    var statusText: NSColor { .gray }
    var border: NSColor { .gray }
    var rowSeparator: NSColor { .gray }
    var mutedText: NSColor { .gray }
    var statusBackground: NSColor { .black }
    var smallFont: NSFont { .systemFont(ofSize: 9) }
    var buttonBackground: NSColor { NSColor(srgbRed: 0, green: 0.6, blue: 0, alpha: 1) }
    var buttonForeground: NSColor { NSColor(srgbRed: 1, green: 1, blue: 0, alpha: 1) }
    var secondaryButtonBackground: NSColor { NSColor(srgbRed: 0.2, green: 0.2, blue: 0.5, alpha: 1) }
    var secondaryButtonForeground: NSColor { NSColor(srgbRed: 0.8, green: 0.8, blue: 1, alpha: 1) }
    func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { .darkGray }
}

/// Tests for `ThemedPillButton`.
@MainActor
final class ThemedPillButtonTests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()
        await MainActor.run { ThemedControls.palette = GreenButtonPalette() }
    }

    override func tearDown() async throws {
        await MainActor.run { ThemedControls.palette = SystemPalette() }
        try await super.tearDown()
    }

    private func titleColour(_ b: ThemedPillButton) -> NSColor? {
        b.attributedTitle.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor
    }

    private func same(_ a: NSColor?, _ b: NSColor) -> Bool {
        guard let x = a?.usingColorSpace(.sRGB), let y = b.usingColorSpace(.sRGB) else { return false }
        return abs(x.redComponent - y.redComponent) + abs(x.greenComponent - y.greenComponent) + abs(x.blueComponent - y.blueComponent)
            + abs(x.alphaComponent - y.alphaComponent) < 0.01
    }

    func testAPillIsASolidSecondaryButtonByDefault() {
        let b = ThemedPillButton(title: "Browse…")
        XCTAssertFalse(b.prominent)
        let fill = b.layer?.backgroundColor.flatMap(NSColor.init(cgColor:))
        XCTAssertTrue(same(fill, GreenButtonPalette().secondaryButtonBackground), "the palette's opaque secondary fill, not a tint")
        XCTAssertEqual(fill?.alphaComponent ?? 0, 1, accuracy: 0.001, "opaque")
        XCTAssertTrue(same(titleColour(b), GreenButtonPalette().secondaryButtonForeground))
        XCTAssertEqual(b.layer?.borderWidth, 1, "a hairline, so it holds its shape on a card")
    }

    func testPressingASecondaryButtonDeepensItsFill() {
        let b = ThemedPillButton(title: "Browse…")
        b.highlight(true)
        XCTAssertFalse(same(b.layer?.backgroundColor.flatMap(NSColor.init(cgColor:)), GreenButtonPalette().secondaryButtonBackground))
    }

    func testTheMainActionIsSolidInThePalettesButtonColours() {
        let b = ThemedPillButton(title: "Send")
        b.prominent = true
        XCTAssertTrue(same(b.layer?.backgroundColor.flatMap(NSColor.init(cgColor:)), GreenButtonPalette().buttonBackground), "solid green")
        XCTAssertTrue(same(titleColour(b), GreenButtonPalette().buttonForeground))
        XCTAssertEqual(b.layer?.borderWidth, 0, "no edge on a solid button")
    }

    func testPressingTheMainActionDeepensItsFill() {
        let b = ThemedPillButton(title: "Send")
        b.prominent = true
        b.highlight(true)
        XCTAssertFalse(same(b.layer?.backgroundColor.flatMap(NSColor.init(cgColor:)), GreenButtonPalette().buttonBackground))
        b.highlight(false)
        XCTAssertTrue(same(b.layer?.backgroundColor.flatMap(NSColor.init(cgColor:)), GreenButtonPalette().buttonBackground))
    }

    func testADisabledPillDimsAndAnEnabledOneIsFullStrength() {
        for prominent in [false, true] {
            let b = ThemedPillButton(title: "+ Row")
            b.prominent = prominent
            XCTAssertEqual(titleColour(b)?.alphaComponent ?? -1, 1, accuracy: 0.001)
            b.isEnabled = false
            XCTAssertEqual(titleColour(b)?.alphaComponent ?? -1, 0.4, accuracy: 0.001, "the stock bezel greys out")
            b.isEnabled = true
            XCTAssertEqual(titleColour(b)?.alphaComponent ?? -1, 1, accuracy: 0.001)
        }
    }

    /// A palette that names no button colour gets its accent and the text on it, and for every other button an
    /// opaque surface a step off the page with its text colour.
    func testAPaletteWithoutButtonColoursUsesItsAccent() {
        let system = SystemPalette()
        XCTAssertEqual(system.buttonBackground, system.accent)
        XCTAssertEqual(system.buttonForeground, system.onAccent)
        XCTAssertEqual(system.secondaryButtonBackground, system.elevatedSurface(dark: 0.22, light: 0.16))
        XCTAssertEqual(system.secondaryButtonForeground, system.foreground)
    }
}
