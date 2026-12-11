//
//  NSColorCompositeTests.swift
//  AppKitViewsTests
//
//  A colour laid over a page: exact for an opaque colour, the page for a clear one, a mix by alpha between.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import XCTest
@testable import AppKitViews

final class NSColorCompositeTests: XCTestCase {
    private let page = NSColor(srgbRed: 0.1, green: 0.2, blue: 0.3, alpha: 1)

    private func channels(_ colour: NSColor) throws -> [Int] {
        let c = try XCTUnwrap(colour.usingColorSpace(.sRGB))
        return [c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent].map { Int(($0 * 255).rounded()) }
    }

    func testAnOpaqueColourComesBackExactlyItself() throws {
        let magenta = NSColor(srgbRed: 1, green: 0, blue: 1, alpha: 1)
        XCTAssertEqual(try channels(magenta.composited(over: page)), [255, 0, 255, 255])
    }

    func testAClearColourIsThePage() throws {
        XCTAssertEqual(try channels(NSColor.clear.composited(over: page)), try channels(page))
    }

    func testATranslucentColourMixesByItsAlphaAndIsOpaque() throws {
        let white = NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12)
        let dark = NSColor(srgbRed: 0x28 / 255.0, green: 0x2C / 255.0, blue: 0x34 / 255.0, alpha: 1)
        // 0x28 + 12 % of the way to 0xFF, and so on: what a 12 % white layer shows over that page.
        XCTAssertEqual(try channels(white.composited(over: dark)), [0x42, 0x45, 0x4C, 255])
        let half = NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 0.5)
        XCTAssertEqual(try channels(half.composited(over: NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))), [128, 0, 128, 255])
    }

    func testOverATranslucentPageTheAlphasAdd() throws {
        let half = NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.5)
        let under = NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.5)
        XCTAssertEqual(try channels(half.composited(over: under))[3], 191)
    }

    func testAColourInAnotherSpaceIsReadInSRGB() throws {
        let grey = NSColor(white: 0.5, alpha: 1)
        let viaSRGB = try channels(try XCTUnwrap(grey.usingColorSpace(.sRGB)))
        XCTAssertEqual(try channels(grey.composited(over: page)), viaSRGB)
    }
}
