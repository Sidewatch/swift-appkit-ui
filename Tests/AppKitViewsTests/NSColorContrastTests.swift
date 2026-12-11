//
//  NSColorContrastTests.swift
//  AppKitViewsTests
//
//  WCAG luminance and contrast against the published reference values.
//
//  Created by David Sherlock on 10/13/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import AppKitViews

final class NSColorContrastTests: XCTestCase {
    private func hex(_ s: String) -> NSColor { NSColor(hex: s)! }

    func testBlackOnWhiteIsTwentyOne() {
        XCTAssertEqual(hex("#000000").contrastRatio(with: hex("#ffffff")), 21, accuracy: 0.001)
        XCTAssertEqual(hex("#ffffff").contrastRatio(with: hex("#000000")), 21, accuracy: 0.001, "order does not matter")
    }

    func testAColourAgainstItselfIsOne() {
        XCTAssertEqual(hex("#635bff").contrastRatio(with: hex("#635bff")), 1, accuracy: 0.0001)
    }

    func testKnownPairs() {
        // WebAIM's reference values: #777777 on white is 4.48:1, #0000ff on white 8.59:1.
        XCTAssertEqual(hex("#777777").contrastRatio(with: hex("#ffffff")), 4.48, accuracy: 0.01)
        XCTAssertEqual(hex("#0000ff").contrastRatio(with: hex("#ffffff")), 8.59, accuracy: 0.01)
    }

    func testANearBackgroundColourReadsAsLowContrast() {
        // zinc-900 on a One Dark background: the case that hid a colour underline.
        XCTAssertLessThan(hex("#18181b").contrastRatio(with: hex("#282c34")), 1.5)
        XCTAssertGreaterThan(hex("#16a34a").contrastRatio(with: hex("#282c34")), 3)
    }

    /// A switch's knob over a track: white down to 2 to 1 against it, a soft black under that.
    func testAKnobIsWhiteUnlessWhiteIsLostOnTheTrack() {
        let soft = NSColor.black.withAlphaComponent(0.85)
        XCTAssertEqual(hex("#c8ff00").knobOnTop, soft, "a lime: white reads at 1.2 to 1")
        XCTAssertEqual(hex("#ffafc5").knobOnTop, soft, "a pale pink: 1.7 to 1")
        XCTAssertEqual(hex("#61afef").knobOnTop, .white, "a mid blue: 2.4 to 1")
        XCTAssertEqual(hex("#0000ff").knobOnTop, .white)
        XCTAssertEqual(hex("#000000").knobOnTop, .white)
        XCTAssertEqual(hex("#ffffff").knobOnTop, soft)
        // Either side of the floor: #b7b7b7 is 2.01 to 1 against white, #b8b8b8 1.98.
        XCTAssertGreaterThan(hex("#b7b7b7").contrastRatio(with: .white), NSColor.knobContrastFloor)
        XCTAssertLessThan(hex("#b8b8b8").contrastRatio(with: .white), NSColor.knobContrastFloor)
        XCTAssertEqual(hex("#b7b7b7").knobOnTop, .white)
        XCTAssertEqual(hex("#b8b8b8").knobOnTop, soft)
    }

    /// The knob is not text: between the two rules lie the accents whose text goes dark while the knob stays white.
    func testAKnobKeepsWhiteWhereTextGoesDark() {
        XCTAssertEqual(hex("#61afef").textOnTop, NSColor.black.withAlphaComponent(0.85))
        XCTAssertEqual(hex("#61afef").knobOnTop, .white)
    }

    func testAColourWithNoSRGBFormTakesAWhiteKnob() throws {
        let image = NSImage(size: NSSize(width: 2, height: 2))
        XCTAssertEqual(NSColor(patternImage: image).knobOnTop, .white)
    }
}
