//
//  InnerGridTableViewTests.swift
//  ThemedControlsTests
//
//  A table's vertical grid lines divide columns; they do not frame the table.
//
//  Created by David Sherlock on 9/25/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import AppKit
@testable import ThemedControls

@MainActor
final class InnerGridTableViewTests: XCTestCase {
    private func table(columns: Int) -> InnerGridTableView {
        let t = InnerGridTableView(frame: NSRect(x: 0, y: 0, width: 400, height: 100))
        for i in 0..<columns {
            let c = NSTableColumn(identifier: .init("c\(i)"))
            c.width = 100
            t.addTableColumn(c)
        }
        return t
    }

    func testADividerSitsBetweenEveryPairOfColumnsAndNowhereElse() {
        let t = table(columns: 4)
        let xs = t.dividerXs
        XCTAssertEqual(xs.count, 3, "four columns have three boundaries — not five")
        XCTAssertFalse(xs.contains { $0 <= t.rect(ofColumn: 0).minX }, "nothing on the leading edge")
        XCTAssertFalse(xs.contains { $0 >= t.rect(ofColumn: 3).maxX - 1.5 }, "nothing on the trailing edge")
        for (i, x) in xs.enumerated() {
            XCTAssertEqual(x, t.rect(ofColumn: i).maxX - 1, accuracy: 0.01, "between column \(i) and \(i + 1)")
        }
    }

    func testOneColumnHasNoDividerAtAll() {
        XCTAssertTrue(table(columns: 1).dividerXs.isEmpty, "there is nothing to divide")
        XCTAssertTrue(table(columns: 0).dividerXs.isEmpty)
    }

    /// The lines are DRAWN by the rows, in a hosted table with no grid mask (AppKit draws no grid then): ink
    /// at the column boundary and along each row's bottom, the table's own edges clear, and a selected row
    /// keeps its lines.
    func testRowsDrawTheDividerAndTheirHairlineAndTheEdgesStayClear() throws {
        let host = HostedTable(InnerGridTableView(frame: NSRect(x: 0, y: 0, width: 200, height: 100)), columns: 2, separators: true)
        let t = try XCTUnwrap(host.table as? InnerGridTableView)
        t.dividerColor = .white
        t.selectRowIndexes([1], byExtendingSelection: false)
        let rep = try host.render()
        let scale = CGFloat(rep.pixelsWide) / t.bounds.width
        func lit(_ x: CGFloat, _ y: CGFloat) -> Bool {
            (rep.colorAt(x: min(rep.pixelsWide - 1, Int(x * scale)), y: min(rep.pixelsHigh - 1, Int(y * scale)))?.brightnessComponent ?? 0)
                > 0.5
        }
        let divider = t.rect(ofColumn: 0).maxX - 1
        for row in [0, 2] {
            let r = t.rect(ofRow: row)
            XCTAssertTrue(lit(divider, r.midY), "row \(row): a divider between the two columns")
            XCTAssertTrue(lit(r.midX / 2, r.maxY - 0.5), "row \(row): its bottom hairline")
            XCTAssertFalse(lit(0.5, r.midY), "row \(row): nothing down the table's leading edge")
            XCTAssertFalse(lit(t.bounds.maxX - 1, r.midY), "row \(row): nothing down its trailing edge")
        }
        // The selected row is filled with the selection; its divider is still drawn, white, on top.
        let selected = t.rect(ofRow: 1)
        let ink = rep.colorAt(x: Int(divider * scale), y: Int(selected.midY * scale))?.usingColorSpace(.sRGB)
        let fill = rep.colorAt(x: Int(selected.midX / 2 * scale), y: Int(selected.midY * scale))?.usingColorSpace(.sRGB)
        XCTAssertGreaterThan(ink?.brightnessComponent ?? 0, 0.95, "the selected row keeps its divider")
        XCTAssertLessThan(ink?.saturationComponent ?? 1, 0.05, "white, over the selection")
        XCTAssertNotEqual(ink, fill)
        XCTAssertTrue(t.gridStyleMask.isEmpty)
    }
}

/// A view-based table hosted in a window, black, with three rows of `ThemedRowView`.
@MainActor
final class HostedTable: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    let table: NSTableView
    let window: NSWindow
    let separators: Bool

    init(_ table: NSTableView, columns: Int, separators: Bool) {
        self.table = table
        self.separators = separators
        window = NSWindow(contentRect: table.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        super.init()
        for i in 0..<columns {
            let c = NSTableColumn(identifier: .init("c\(i)"))
            c.width = table.frame.width / CGFloat(columns)
            table.addTableColumn(c)
        }
        table.gridStyleMask = []
        table.intercellSpacing = .zero
        table.backgroundColor = .black
        table.rowHeight = 22
        table.dataSource = self
        table.delegate = self
        window.contentView = table
        table.reloadData()
        table.layoutSubtreeIfNeeded()
    }

    func render() throws -> NSBitmapImageRep {
        table.layoutSubtreeIfNeeded()
        let rep = try XCTUnwrap(table.bitmapImageRepForCachingDisplay(in: table.bounds))
        table.cacheDisplay(in: table.bounds, to: rep)
        return rep
    }

    func numberOfRows(in tableView: NSTableView) -> Int { 3 }
    func tableView(_ tv: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? { NSView() }
    func tableView(_ tv: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        ThemedRowView(accentBar: 0, drawsSeparator: separators)
    }
}
