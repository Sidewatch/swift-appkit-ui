//
//  PaneLineViewTests.swift
//  ThemedControlsTests
//
//  The line between two panes is the palette's pane divider over the page it is told it lies on.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKitViews
import XCTest
@testable import ThemedControls

@MainActor final class PaneLineViewTests: XCTestCase {
    nonisolated private static let red = NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
    nonisolated private static let blue = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
    nonisolated private static let magenta = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
    nonisolated private static let yellow = NSColor(srgbRed: 1, green: 1, blue: 0, alpha: 1)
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
        var border: NSColor { PaneLineViewTests.yellow }
        var rowSeparator: NSColor { .gray }
        var paneDivider: NSColor { divider }
        var mutedText: NSColor { .gray }
        var statusBackground: NSColor { .black }
        var smallFont: NSFont { .systemFont(ofSize: 9) }
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { .darkGray }
    }

    /// A palette written before there was a pane divider: it names none.
    private struct Older: ControlPalette {
        var isDark: Bool { true }
        var accent: NSColor { .orange }
        var foreground: NSColor { .white }
        var selection: NSColor { .gray }
        var sidebarBackground: NSColor { .black }
        var sidebarText: NSColor { .gray }
        var statusText: NSColor { .gray }
        var border: NSColor { PaneLineViewTests.yellow }
        var rowSeparator: NSColor { .gray }
        var mutedText: NSColor { .gray }
        var statusBackground: NSColor { .black }
        var smallFont: NSFont { .systemFont(ofSize: 9) }
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { .darkGray }
    }

    private var window: NSWindow!

    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        window?.orderOut(nil)
        window = nil
        super.tearDown()
    }

    /// A red, layer-backed window: what happens to be behind a line its host placed by hand.
    private func host() -> NSView {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        window.contentView = content
        content.wantsLayer = true
        content.layer?.backgroundColor = Self.red.cgColor
        return content
    }

    /// A line 10 pt wide down the middle of the window, so a sample falls well inside it.
    private func line(backdrop: @escaping () -> NSColor?) -> PaneLineView {
        let line = PaneLineView(backdrop: backdrop)
        line.frame = NSRect(x: 50, y: 0, width: 10, height: 100)
        host().addSubview(line)
        return line
    }

    /// The colour the window's layers draw at `x`, after the display pass a turn of the run loop brings.
    private func drawn(at x: Int) throws -> [Int] {
        let content = try XCTUnwrap(window.contentView)
        content.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        let rep = try XCTUnwrap(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 200, pixelsHigh: 100, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        content.layer?.render(in: try XCTUnwrap(NSGraphicsContext(bitmapImageRep: rep)).cgContext)
        let colour = try XCTUnwrap(rep.colorAt(x: x, y: 50))
        return [colour.redComponent, colour.greenComponent, colour.blueComponent].map { Int(($0 * 255).rounded()) }
    }

    /// `ink` laid over `page` by the window's own layers, beside the line: the same colours through the same path.
    private func reference(_ ink: NSColor, over page: NSColor) throws -> [Int] {
        let content = try XCTUnwrap(window.contentView)
        let under = NSView(frame: NSRect(x: 120, y: 0, width: 10, height: 100))
        under.wantsLayer = true
        under.layer?.backgroundColor = page.cgColor
        let over = NSView(frame: under.bounds)
        over.wantsLayer = true
        over.layer?.backgroundColor = ink.cgColor
        under.addSubview(over)
        content.addSubview(under)
        defer { under.removeFromSuperview() }
        return try drawn(at: 125)
    }

    private func near(_ a: [Int], _ b: [Int], within tolerance: Int = 2) -> Bool { zip(a, b).allSatisfy { abs($0 - $1) <= tolerance } }

    func testTheLineIsThePaneDividerAndNotTheBorder() throws {
        ThemedControls.palette = Named(divider: Self.magenta)
        _ = line(backdrop: { Self.blue })
        XCTAssertEqual(try drawn(at: 55), [255, 0, 255])
        XCTAssertEqual(try drawn(at: 20), [255, 0, 0], "only the line is painted")
    }

    /// The divider may be translucent: it lies over the page the line is told about, whatever is behind the view.
    func testATranslucentDividerLiesOverTheBackdropNotWhatIsBehind() throws {
        ThemedControls.palette = Named(divider: Self.halfWhite)
        _ = line(backdrop: { Self.blue })
        let painted = try drawn(at: 55)
        XCTAssertTrue(near(painted, try reference(Self.halfWhite, over: Self.blue)), "\(painted)")
        XCTAssertFalse(near(painted, try reference(Self.halfWhite, over: Self.red)), "the red behind the view shows through: \(painted)")
    }

    func testAClearDividerShowsTheBackdropAlone() throws {
        ThemedControls.palette = Named(divider: .clear)
        _ = line(backdrop: { Self.blue })
        XCTAssertEqual(try drawn(at: 55), [0, 0, 255])
    }

    /// A host that names no backdrop gets the divider as it is, over what is behind.
    func testWithNoBackdropTheDividerLiesOverWhatIsBehind() throws {
        ThemedControls.palette = Named(divider: Self.halfWhite)
        _ = line(backdrop: { nil })
        let painted = try drawn(at: 55)
        XCTAssertTrue(near(painted, try reference(Self.halfWhite, over: Self.red)), "\(painted)")
    }

    func testAPaletteChangeAndANewBackdropRepaintTheLine() throws {
        ThemedControls.palette = Named(divider: Self.magenta)
        let line = line(backdrop: { Self.blue })
        XCTAssertEqual(try drawn(at: 55), [255, 0, 255])
        ThemedControls.palette = Named(divider: .clear)
        NotificationCenter.default.post(name: ThemedControls.paletteDidChange, object: nil)
        XCTAssertEqual(try drawn(at: 55), [0, 0, 255], "the new palette's divider, with nothing else asking")
        line.backdrop = { Self.yellow }
        XCTAssertEqual(try drawn(at: 55), [255, 255, 0], "the new page under a clear divider")
    }

    /// The backdrop is read as the line paints, so a page colour that changes with the palette is followed.
    func testTheBackdropIsReadEachTimeTheLinePaints() throws {
        ThemedControls.palette = Named(divider: .clear)
        var page = Self.blue
        _ = line(backdrop: { page })
        XCTAssertEqual(try drawn(at: 55), [0, 0, 255])
        page = Self.yellow
        NotificationCenter.default.post(name: ThemedControls.paletteDidChange, object: nil)
        XCTAssertEqual(try drawn(at: 55), [255, 255, 0])
    }

    func testAPaletteThatNamesNoPaneDividerGivesItsBorder() throws {
        ThemedControls.palette = Older()
        XCTAssertEqual(ThemedControls.palette.paneDivider, Self.yellow)
        _ = line(backdrop: { Self.blue })
        XCTAssertEqual(try drawn(at: 55), [255, 255, 0])
    }

    func testTheLineKeepsNoBackingStore() throws {
        ThemedControls.palette = Named(divider: Self.magenta)
        let line = line(backdrop: { Self.blue })
        _ = try drawn(at: 55)
        XCTAssertNil(line.layer?.contents, "a colour on its layer, never a bitmap of the line")
    }
}
