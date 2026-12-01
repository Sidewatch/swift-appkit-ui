//
//  ThemedRowViewSeparatorTests.swift
//  ThemedControlsTests
//
//  A row draws its own hairline in the palette's row separator, only when asked.
//
//  Created by David Sherlock on 12/1/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import AppKit
@testable import ThemedControls

@MainActor
final class ThemedRowViewSeparatorTests: XCTestCase {
    override func setUp() async throws {
        try await super.setUp()
        await MainActor.run { ThemedControls.palette = GreenButtonPalette() }
    }

    override func tearDown() async throws {
        await MainActor.run { ThemedControls.palette = SystemPalette() }
        try await super.tearDown()
    }

    /// The bottom of each row, in a plain table: the palette's row separator (gray here) when the row draws its
    /// separator, the table's black when it does not.
    func testARowDrawsItsHairlineInThePalettesRowSeparatorOnlyWhenAsked() throws {
        for separators in [true, false] {
            let host = HostedTable(NSTableView(frame: NSRect(x: 0, y: 0, width: 200, height: 100)), columns: 1, separators: separators)
            let rep = try host.render()
            let scale = CGFloat(rep.pixelsWide) / host.table.bounds.width
            let r = host.table.rect(ofRow: 0)
            let bottom = rep.colorAt(x: Int(r.midX * scale), y: Int((r.maxY - 0.5) * scale))?.brightnessComponent ?? -1
            let middle = rep.colorAt(x: Int(r.midX * scale), y: Int(r.midY * scale))?.brightnessComponent ?? -1
            if separators {
                XCTAssertGreaterThan(bottom, 0.3, "a gray hairline along the row's bottom")
            } else {
                XCTAssertLessThan(bottom, 0.1, "no line: the table's black")
            }
            XCTAssertLessThan(middle, 0.1, "the row itself stays the table's black")
        }
    }
}
