//
//  SelectedRowTintTests.swift
//  ThemedControlsTests
//
//  One colour over a cell's labels and symbols while its row is selected, each keeping its opacity, and theirs back after.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import ThemedControls

@MainActor final class SelectedRowTintTests: XCTestCase {
    private let red = NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)
    private let green = NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)
    private let ink = NSColor(srgbRed: 0, green: 0, blue: 0.5, alpha: 1)

    /// A cell: a name, a dim detail inside a nested view, a tinted symbol, an untinted one and a button.
    private func cell() -> (root: NSView, name: NSTextField, detail: NSTextField, symbol: NSImageView, plain: NSImageView, button: NSButton)
    {
        let root = NSView()
        let name = NSTextField(labelWithString: "name")
        name.textColor = red
        let detail = NSTextField(labelWithString: "detail")
        detail.textColor = green.withAlphaComponent(0.5)
        let nested = NSView()
        nested.addSubview(detail)
        let symbol = NSImageView()
        symbol.contentTintColor = green
        let plain = NSImageView()
        let button = NSButton()
        button.contentTintColor = red.withAlphaComponent(0.4)
        [name, nested, symbol, plain, button].forEach(root.addSubview)
        return (root, name, detail, symbol, plain, button)
    }

    func testTheTintGoesOverEverythingAndEachKeepsItsOpacity() {
        let made = cell()
        let tint = SelectedRowTint()
        tint.capture(in: made.root)
        XCTAssertEqual(made.name.textColor, red, "capturing changes nothing while no tint shows")
        tint.apply(ink)
        XCTAssertEqual(made.name.textColor, ink)
        XCTAssertEqual(made.detail.textColor, ink.withAlphaComponent(0.5), "what was dim stays dim, in a nested view too")
        XCTAssertEqual(made.symbol.contentTintColor, ink)
        XCTAssertEqual(made.plain.contentTintColor, ink, "a symbol with no tint of its own takes it")
        XCTAssertEqual(made.button.contentTintColor, ink.withAlphaComponent(0.4))
        XCTAssertEqual(tint.tint, ink)

        tint.apply(nil)
        XCTAssertEqual(made.name.textColor, red)
        XCTAssertEqual(made.detail.textColor, green.withAlphaComponent(0.5))
        XCTAssertEqual(made.symbol.contentTintColor, green)
        XCTAssertNil(made.plain.contentTintColor, "and one that had none has none again")
        XCTAssertEqual(made.button.contentTintColor, red.withAlphaComponent(0.4))
    }

    /// A cell configured again while its row is selected (a file's git state changes under the selection) shows
    /// its new colours under the tint, and gets the new ones back, never the ones from before.
    func testACellConfiguredAgainWhileSelectedKeepsTheTintAndItsNewColours() {
        let made = cell()
        let tint = SelectedRowTint()
        tint.capture(in: made.root)
        tint.apply(ink)
        made.name.textColor = green.withAlphaComponent(0.25)
        tint.capture(in: made.root)
        XCTAssertEqual(made.name.textColor, ink.withAlphaComponent(0.25), "still under the tint")
        XCTAssertEqual(made.symbol.contentTintColor, ink, "and so is what the cell did not touch")
        tint.apply(nil)
        XCTAssertEqual(made.name.textColor, green.withAlphaComponent(0.25), "the colour it was last given, not the first")
        XCTAssertEqual(made.symbol.contentTintColor, green, "what it did not touch gets its own back, not the tint it was wearing")
        XCTAssertEqual(made.detail.textColor, green.withAlphaComponent(0.5))
        XCTAssertNil(made.plain.contentTintColor)
    }

    func testATranslucentTintMultipliesOpacities() {
        XCTAssertEqual(SelectedRowTint.color(red.withAlphaComponent(0.5), under: ink.withAlphaComponent(0.5)), ink.withAlphaComponent(0.25))
        XCTAssertEqual(SelectedRowTint.color(red, under: nil), red)
        XCTAssertEqual(SelectedRowTint.color(nil, under: ink), ink)
        XCTAssertNil(SelectedRowTint.color(nil, under: nil))
    }
}
