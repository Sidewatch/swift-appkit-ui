//
//  PaneDividerPaintTests.swift
//  PaneLayoutTests
//
//  The hairline between two panes is the palette's pane divider, laid over the panes.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import ThemedControls
import XCTest
@testable import PaneLayout

@MainActor final class PaneDividerPaintTests: XCTestCase {
    nonisolated private static let magenta = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
    nonisolated private static let yellow = NSColor(srgbRed: 1, green: 1, blue: 0, alpha: 1)
    nonisolated private static let blue = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
    nonisolated private static let halfWhite = NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.5)

    /// A palette whose border is yellow and whose pane divider is whatever the test names.
    private struct Named: ControlPalette {
        var divider: NSColor
        var isDark: Bool { true }
        var accent: NSColor { .orange }
        var foreground: NSColor { .white }
        var selection: NSColor { .gray }
        var sidebarBackground: NSColor { .black }
        var sidebarText: NSColor { .gray }
        var statusText: NSColor { .gray }
        var border: NSColor { PaneDividerPaintTests.yellow }
        var rowSeparator: NSColor { .gray }
        var paneDivider: NSColor { divider }
        var mutedText: NSColor { .gray }
        var statusBackground: NSColor { .black }
        var smallFont: NSFont { .systemFont(ofSize: 9) }
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { .darkGray }
    }

    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    /// The first divider of a two-pane axis.
    private func divider(_ orientation: PaneOrientation) throws -> PaneDividerView {
        let axis = PaneAxisView(orientation: orientation)
        axis.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
        axis.setMembers([NSView(), NSView()])
        axis.layoutSubtreeIfNeeded()
        let divider = try XCTUnwrap(axis.subviews.compactMap { $0 as? PaneDividerView }.first)
        // Held by the test through its divider: the divider's own reference to its axis is weak.
        objc_setAssociatedObject(divider, "axis", axis, .OBJC_ASSOCIATION_RETAIN)
        return divider
    }

    /// A blue bitmap of `size` points at two pixels a point, `body` drawing into it: a hairline centred on a
    /// whole point covers whole pixels there, whatever screen the tests run beside.
    private func bitmap(_ size: NSSize, _ body: () -> Void) throws -> NSBitmapImageRep {
        let rep = try XCTUnwrap(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 2, pixelsHigh: Int(size.height) * 2, bitsPerSample: 8,
                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        let context = try XCTUnwrap(NSGraphicsContext(bitmapImageRep: rep))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: 2, y: 2)
        Self.blue.setFill()
        NSRect(origin: .zero, size: size).fill()
        body()
        NSGraphicsContext.restoreGraphicsState()
        return rep
    }

    private func channels(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) throws -> [Int] {
        let colour = try XCTUnwrap(rep.colorAt(x: x, y: y))
        return [colour.redComponent, colour.greenComponent, colour.blueComponent].map { Int(($0 * 255).rounded()) }
    }

    /// What the divider draws over blue: on its hairline, and beside it within the hit strip.
    private func painted(_ divider: PaneDividerView) throws -> (line: [Int], strip: [Int]) {
        let size = divider.bounds.size
        let rep = try bitmap(size) { divider.draw(divider.bounds) }
        let vertical = size.width < size.height
        let middle = (x: Int(size.width), y: Int(size.height))  // the strip's centre, in pixels
        return vertical
            ? (try channels(rep, middle.x, middle.y), try channels(rep, 1, middle.y))
            : (try channels(rep, middle.x, middle.y), try channels(rep, middle.x, 1))
    }

    /// `colour` filled over blue the way a view fills over what is under it.
    private func reference(_ colour: NSColor) throws -> [Int] {
        let rep = try bitmap(NSSize(width: 4, height: 4)) {
            colour.setFill()
            NSRect(x: 0, y: 0, width: 4, height: 4).fill(using: .sourceOver)
        }
        return try channels(rep, 4, 4)
    }

    func testTheHairlineIsThePaneDividerNotTheBorder() throws {
        ThemedControls.palette = Named(divider: Self.magenta)
        for orientation in [PaneOrientation.horizontal, .vertical] {
            let drawn = try painted(try divider(orientation))
            XCTAssertEqual(drawn.line, [255, 0, 255], "\(orientation)")
            XCTAssertEqual(drawn.strip, [0, 0, 255], "the rest of the hit strip is clear, \(orientation)")
        }
    }

    /// A translucent divider lies over the panes; it does not cut their colour out.
    func testATranslucentDividerLiesOverThePanes() throws {
        ThemedControls.palette = Named(divider: Self.halfWhite)
        let drawn = try painted(try divider(.horizontal))
        XCTAssertEqual(drawn.line, try reference(Self.halfWhite))
        XCTAssertNotEqual(drawn.line, [255, 255, 255])
        XCTAssertNotEqual(drawn.line, [0, 0, 255])
    }

    func testAClearDividerLeavesThePanesAsTheyAre() throws {
        ThemedControls.palette = Named(divider: .clear)
        XCTAssertEqual(try painted(try divider(.horizontal)).line, [0, 0, 255])
    }

    /// In a window, through its layers: a palette change alone repaints the hairline.
    func testAPaletteChangeRepaintsTheHairline() throws {
        ThemedControls.palette = Named(divider: Self.magenta)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled], backing: .buffered, defer: false)
        let axis = PaneAxisView(orientation: .horizontal)
        axis.frame = NSRect(x: 0, y: 0, width: 400, height: 300)
        window.contentView = axis
        axis.wantsLayer = true
        let panes = [NSView(), NSView()]
        for pane in panes {
            pane.wantsLayer = true
            pane.layer?.backgroundColor = Self.blue.cgColor
        }
        axis.setMembers(panes)
        axis.layoutSubtreeIfNeeded()
        let edge = Int(panes[0].frame.maxX)
        XCTAssertEqual(edge, 200)

        /// The colour on the boundary between the panes, the window's layers drawn at two pixels a point.
        func onTheBoundary() throws -> [Int] {
            axis.layoutSubtreeIfNeeded()
            axis.displayIfNeeded()
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
            let rep = try bitmap(NSSize(width: 400, height: 300)) {
                if let context = NSGraphicsContext.current?.cgContext { axis.layer?.render(in: context) }
            }
            return try channels(rep, edge * 2, 300)
        }

        let before = try onTheBoundary()
        XCTAssertGreaterThan(before[0], 100, "the hairline is there, in the divider's red and blue: \(before)")
        // Rendering a window's layers draws each view afresh, so it cannot show a view that was never asked to
        // draw again; the divider's layer says whether it was.
        let layer = try XCTUnwrap(axis.subviews.compactMap { $0 as? PaneDividerView }.first?.layer)
        layer.displayIfNeeded()
        XCTAssertFalse(layer.needsDisplay(), "drawn, and nothing has changed")
        ThemedControls.palette = Named(divider: .clear)
        NotificationCenter.default.post(name: ThemedControls.paletteDidChange, object: nil)
        XCTAssertTrue(layer.needsDisplay(), "a palette change asks the hairline to draw again, with nothing else asking")
        XCTAssertEqual(try onTheBoundary(), [0, 0, 255], "and it draws the new palette's clear divider")
    }
}
