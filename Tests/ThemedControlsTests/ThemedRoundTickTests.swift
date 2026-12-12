//
//  ThemedRoundTickTests.swift
//  ThemedControlsTests
//
//  Tests for the round tick: what it draws on and off, and that a click ticks it.
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest

@testable import ThemedControls

/// Tests for the round tick: what it draws on and off, and that a click ticks it.
@MainActor
final class ThemedRoundTickTests: XCTestCase {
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
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { .black }
    }

    private let lime = NSColor(srgbRed: 0.8, green: 1, blue: 0, alpha: 1)
    private let blue = NSColor(srgbRed: 0.1, green: 0.3, blue: 0.9, alpha: 1)

    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    private func tick(on: Bool, accent: NSColor, enabled: Bool = true) -> ThemedRoundTick {
        ThemedControls.palette = Accented(accent: accent)
        let t = ThemedRoundTick(frame: NSRect(x: 0, y: 0, width: 24, height: 24))
        t.state = on ? .on : .off
        t.isEnabled = enabled
        return t
    }

    /// The colour drawn at `point` (in the tick's own coordinates).
    private func pixel(_ t: ThemedRoundTick, _ point: NSPoint) throws -> NSColor {
        let rep = try XCTUnwrap(t.bitmapImageRepForCachingDisplay(in: t.bounds))
        t.cacheDisplay(in: t.bounds, to: rep)
        let scale = CGFloat(rep.pixelsWide) / t.bounds.width
        // The rep's rows run from the top.
        let y = t.isFlipped ? point.y : t.bounds.height - point.y
        return try XCTUnwrap(rep.colorAt(x: Int(point.x * scale), y: Int(y * scale))?.usingColorSpace(.sRGB))
    }

    private func luma(_ c: NSColor) -> CGFloat { 0.2126 * c.redComponent + 0.7152 * c.greenComponent + 0.0722 * c.blueComponent }

    func testOnIsTheAccentFilledWithACheckThatReadsOnIt() throws {
        let onBlue = tick(on: true, accent: blue)
        let fill = try pixel(onBlue, onBlue.checkPoint(0.5, 0.82))
        XCTAssertEqual(fill.blueComponent, 0.9, accuracy: 0.06, "the circle is the accent")
        XCTAssertGreaterThan(luma(try pixel(onBlue, onBlue.checkPoint(0.44, 0.34))), 0.85, "a white check on a dark accent")
        let onLime = tick(on: true, accent: lime)
        XCTAssertLessThan(luma(try pixel(onLime, onLime.checkPoint(0.44, 0.34))), 0.3, "a dark check on a light accent")
    }

    func testOffIsARingWithAnEmptyMiddle() throws {
        let off = tick(on: false, accent: blue)
        XCTAssertEqual(try pixel(off, off.checkPoint(0.5, 0.5)).alphaComponent, 0, accuracy: 0.01, "nothing in the middle")
        let edge = NSPoint(x: off.circleRect.minX + 0.9, y: off.circleRect.midY)
        XCTAssertGreaterThan(try pixel(off, edge).alphaComponent, 0.2, "a ring at the edge")
    }

    func testADisabledTickShowsNoTickEvenWhenOn() throws {
        let t = tick(on: true, accent: blue, enabled: false)
        XCTAssertEqual(try pixel(t, t.checkPoint(0.5, 0.82)).alphaComponent, 0, accuracy: 0.01)
    }

    func testAClickTicksAndUnticksAndCallsItsAction() {
        let t = tick(on: false, accent: blue)
        final class Target: NSObject {
            var calls = 0
            @objc func hit(_ sender: Any?) { calls += 1 }
        }
        let target = Target()
        t.target = target
        t.action = #selector(Target.hit(_:))
        _ = NSApplication.shared  // a control sends its action through the application
        t.performClick(nil)
        XCTAssertEqual(t.state, .on)
        t.performClick(nil)
        XCTAssertEqual(t.state, .off)
        XCTAssertEqual(target.calls, 2)
    }
}
