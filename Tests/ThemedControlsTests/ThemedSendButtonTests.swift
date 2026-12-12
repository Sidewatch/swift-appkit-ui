//
//  ThemedSendButtonTests.swift
//  ThemedControlsTests
//
//  Tests for the round send button: its colours enabled and disabled, its arrow, and its click.
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest

@testable import ThemedControls

/// Tests for the round send button: its colours enabled and disabled, its arrow, and its click.
@MainActor
final class ThemedSendButtonTests: XCTestCase {
    private struct Palette: ControlPalette {
        var accent: NSColor { .systemPink }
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
        var buttonBackground: NSColor { NSColor(srgbRed: 0, green: 0.6, blue: 0, alpha: 1) }
        var buttonForeground: NSColor { .white }
    }

    override func setUp() {
        super.setUp()
        ThemedControls.palette = Palette()
    }
    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    private func pixel(_ b: ThemedSendButton, _ p: NSPoint) throws -> NSColor {
        let rep = try XCTUnwrap(b.bitmapImageRepForCachingDisplay(in: b.bounds))
        b.cacheDisplay(in: b.bounds, to: rep)
        let scale = CGFloat(rep.pixelsWide) / b.bounds.width
        let y = b.isFlipped ? p.y : b.bounds.height - p.y
        return try XCTUnwrap(rep.colorAt(x: Int(p.x * scale), y: Int(y * scale))?.usingColorSpace(.sRGB))
    }

    private func made() -> ThemedSendButton {
        let b = ThemedSendButton(label: "Send")
        b.frame = NSRect(x: 0, y: 0, width: 28, height: 28)
        return b
    }

    func testItIsACircleInTheMainButtonColourWithAnArrowInItsText() throws {
        let b = made()
        let c = b.circleRect
        let fill = try pixel(b, NSPoint(x: c.minX + 4, y: c.midY))
        XCTAssertEqual(fill.greenComponent, 0.6, accuracy: 0.05)
        XCTAssertEqual(fill.redComponent, 0, accuracy: 0.05)
        XCTAssertEqual(try pixel(b, NSPoint(x: c.minX + 0.5, y: c.minY + 0.5)).alphaComponent, 0, accuracy: 0.05, "round: no corner")
        XCTAssertGreaterThan(try pixel(b, NSPoint(x: c.midX, y: c.midY)).redComponent, 0.85, "the white arrow's stem at the centre")
        XCTAssertEqual(b.toolTip, "Send")
    }

    func testDisabledItFades() throws {
        let b = made()
        b.isEnabled = false
        let c = b.circleRect
        XCTAssertEqual(try pixel(b, NSPoint(x: c.minX + 4, y: c.midY)).alphaComponent, ThemedSendButton.disabledAlpha, accuracy: 0.05)
    }

    func testAClickCallsItsAction() {
        final class Target: NSObject {
            var calls = 0
            @objc func hit(_ sender: Any?) { calls += 1 }
        }
        let target = Target()
        let b = ThemedSendButton(label: "Send", target: target, action: #selector(Target.hit(_:)))
        _ = NSApplication.shared  // a control sends its action through the application
        b.performClick(nil)
        XCTAssertEqual(target.calls, 1)
    }
}
