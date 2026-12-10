//
//  TintedSplitViewTests.swift
//  AppKitViewsTests
//
//  A split view's divider is the colour it is given, read as the window's layers draw it, and the system's with none.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import AppKit
@testable import AppKitViews

@MainActor final class TintedSplitViewTests: XCTestCase {
    private var window: NSWindow!

    override func tearDown() {
        window?.orderOut(nil)
        window = nil
        super.tearDown()
    }

    /// A view filled with one colour.
    private final class Fill: NSView {
        var colour = NSColor.black
        override func draw(_ dirtyRect: NSRect) {
            colour.setFill()
            bounds.fill()
        }
    }

    private static let page = NSColor(srgbRed: 0x16 / 255.0, green: 0x18 / 255.0, blue: 0x1D / 255.0, alpha: 1)

    /// Two dark panes in a dark, layer-backed window, the divider between them at 150. `early` is run on the
    /// split view before it joins the window or lays anything out, as a host building its window does.
    private func split(
        using type: NSSplitView.Type, appearance: NSAppearance.Name = .darkAqua, early: (NSSplitView) -> Void = { _ in }
    ) -> NSSplitView {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        let content = Fill(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
        content.colour = Self.page
        window.contentView = content
        content.wantsLayer = true
        let split = type.init(frame: content.bounds)
        split.isVertical = true
        split.dividerStyle = .thin
        for _ in 0..<2 {
            let pane = Fill()
            pane.colour = Self.page
            split.addSubview(pane)
        }
        early(split)
        content.addSubview(split)
        split.adjustSubviews()
        split.setPosition(150, ofDividerAt: 0)
        settle()
        return split
    }

    /// Lays out and draws twice, as the run loop's next turns would: AppKit makes a divider's layer on one pass
    /// and places it on the next.
    private func settle() {
        for _ in 0..<2 {
            window.contentView?.layoutSubtreeIfNeeded()
            window.contentView?.display()
            window.displayIfNeeded()
        }
    }

    /// The colour on the divider as the window's layers draw it, and the one a few points into the first pane.
    private func drawn(_ split: NSSplitView) throws -> (divider: [Int], pane: [Int]) {
        settle()
        let content = try XCTUnwrap(window.contentView)
        let rep = try XCTUnwrap(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 400, pixelsHigh: 200, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        content.layer?.render(in: try XCTUnwrap(NSGraphicsContext(bitmapImageRep: rep)).cgContext)
        func channels(_ x: CGFloat) throws -> [Int] {
            let colour = try XCTUnwrap(rep.colorAt(x: Int(x), y: 100))
            return [colour.redComponent, colour.greenComponent, colour.blueComponent].map { Int(($0 * 255).rounded()) }
        }
        let edge = split.subviews[0].frame.maxX
        return (try channels(edge + 0.5), try channels(edge - 20))
    }

    private func near(_ a: [Int], _ b: [Int], within tolerance: Int = 2) -> Bool { zip(a, b).allSatisfy { abs($0 - $1) <= tolerance } }

    func testTheDividerIsDrawnInItsTintAndFollowsAChange() throws {
        let split = try XCTUnwrap(split(using: TintedSplitView.self) as? TintedSplitView)
        split.dividerTint = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255])
        XCTAssertTrue(near(try drawn(split).pane, [0x16, 0x18, 0x1D]), "only the divider wears it")
        split.dividerTint = NSColor(srgbRed: 0, green: 1, blue: 1, alpha: 1)
        XCTAssertEqual(try drawn(split).divider, [0, 255, 255], "a new tint repaints the divider with nothing else asking")
        XCTAssertEqual(split.dividerColor, NSColor(srgbRed: 0, green: 1, blue: 1, alpha: 1))
        XCTAssertEqual(split.dividerThickness, 1, "a tint leaves the divider's room alone")
        XCTAssertEqual(
            split.dividerLayers.count, 1, "the divider is AppKit's own layer; if it stops being one, the tint has nothing to colour")
        XCTAssertNil(split.layer?.contents, "the split view draws nothing itself: no backing store the size of the window for one line")
    }

    /// A translucent tint lies over what is behind the split view, and a clear one hides the line.
    func testATranslucentTintLiesOverThePageAndAClearOneHidesTheLine() throws {
        let split = try XCTUnwrap(split(using: TintedSplitView.self) as? TintedSplitView)
        split.dividerTint = .clear
        let clear = try drawn(split).divider
        XCTAssertTrue(near(clear, [0x16, 0x18, 0x1D]), "\(clear)")
        split.dividerTint = NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.5)
        let half = try drawn(split).divider
        XCTAssertTrue(near(half, [0x8B, 0x8C, 0x8E], within: 3), "white at a half over the page, not white: \(half)")
    }

    /// With no tint the divider is the one NSSplitView draws, and the system's separator named as a tint draws
    /// the same line: a host that names none changes nothing.
    func testWithNoTintTheDividerIsTheSystemsOwn() throws {
        let plain = try drawn(split(using: NSSplitView.self)).divider
        let untinted = try XCTUnwrap(split(using: TintedSplitView.self) as? TintedSplitView)
        XCTAssertNil(untinted.dividerTint)
        let own = try drawn(untinted).divider
        XCTAssertTrue(near(own, plain), "\(own) against NSSplitView's \(plain)")
        XCTAssertFalse(near(plain, [0x16, 0x18, 0x1D]), "the system's line shows on the page")
        untinted.dividerTint = NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12)
        let named = try drawn(untinted).divider
        XCTAssertTrue(near(named, plain), "white at 12 % is the dark separator: \(named) against \(plain)")
        untinted.dividerTint = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        untinted.dividerTint = nil
        XCTAssertTrue(near(try drawn(untinted).divider, plain), "and taking a tint away gives the system's back")
        // The system's own follows the appearance again, as a plain split view's does.
        window.appearance = NSAppearance(named: .aqua)
        let lightOwn = try drawn(untinted).divider
        let lightPlain = try drawn(split(using: NSSplitView.self, appearance: .aqua)).divider
        XCTAssertTrue(near(lightOwn, lightPlain), "\(lightOwn) against NSSplitView's \(lightPlain) in a light window")
        XCTAssertFalse(near(lightOwn, plain), "the light separator is not the dark one")
    }

    /// A host names the tint while it builds its window, before the split view has a divider layer to colour.
    func testATintNamedBeforeTheFirstLayoutIsWorn() throws {
        let split = try XCTUnwrap(
            split(using: TintedSplitView.self) { ($0 as? TintedSplitView)?.dividerTint = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1) }
                as? TintedSplitView)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255])
    }

    /// The tint stays through everything that makes AppKit lay the divider out again: a move, a resize, another
    /// appearance, a pane hidden and shown.
    func testTheTintStaysThroughLayout() throws {
        let split = try XCTUnwrap(split(using: TintedSplitView.self) as? TintedSplitView)
        split.autoresizingMask = [.width, .height]
        split.dividerTint = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        split.setPosition(220, ofDividerAt: 0)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255], "after the divider moved")
        XCTAssertEqual(split.subviews[0].frame.maxX, 220)
        window.appearance = NSAppearance(named: .aqua)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255], "in a light appearance")
        split.subviews[0].isHidden = true
        split.adjustSubviews()
        settle()
        split.subviews[0].isHidden = false
        split.adjustSubviews()
        split.setPosition(150, ofDividerAt: 0)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255], "after a pane was hidden and shown")
        split.needsDisplay = true
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255], "after a redraw")
    }

    /// The split view that hides a pane's divider takes a tint too, still gives a hidden pane no divider, and
    /// the divider that comes back with the pane wears the tint.
    func testTheHiddenPaneSplitViewTakesATint() throws {
        let split = try XCTUnwrap(split(using: HiddenPaneSplitView.self) as? HiddenPaneSplitView)
        split.dividerTint = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255])
        split.subviews[1].isHidden = true
        split.adjustSubviews()
        settle()
        XCTAssertEqual(split.dividerThickness, 0)
        split.subviews[1].isHidden = false
        split.adjustSubviews()
        split.setPosition(150, ofDividerAt: 0)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255], "the pane shown again")
    }

    /// A pane added later brings a divider of its own, which wears the tint as the first does.
    func testADividerMadeLaterWearsTheTint() throws {
        let split = try XCTUnwrap(split(using: TintedSplitView.self) as? TintedSplitView)
        split.dividerTint = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        XCTAssertEqual(try drawn(split).divider, [255, 0, 255])
        let third = Fill()
        third.colour = Self.page
        split.addSubview(third)
        split.adjustSubviews()
        // Whole-point positions, so each divider covers one column of the picture exactly.
        split.setPosition(100, ofDividerAt: 0)
        split.setPosition(250, ofDividerAt: 1)
        settle()
        XCTAssertEqual(split.dividerLayers.count, 2)
        XCTAssertEqual(split.subviews.dropLast().map(\.frame.maxX), [100, 250])
        let content = try XCTUnwrap(window.contentView)
        let rep = try XCTUnwrap(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 400, pixelsHigh: 200, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        content.layer?.render(in: try XCTUnwrap(NSGraphicsContext(bitmapImageRep: rep)).cgContext)
        for pane in split.subviews.dropLast() {
            let colour = try XCTUnwrap(rep.colorAt(x: Int(pane.frame.maxX + 0.5), y: 100))
            let channels = [colour.redComponent, colour.greenComponent, colour.blueComponent].map { Int(($0 * 255).rounded()) }
            XCTAssertEqual(channels, [255, 0, 255], "the divider after the pane ending at \(pane.frame.maxX)")
        }
    }
}
