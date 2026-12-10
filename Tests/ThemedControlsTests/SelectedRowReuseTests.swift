//
//  SelectedRowReuseTests.swift
//  ThemedControlsTests
//
//  A selected row's cell through a real table's reuse: reloaded in place, and handed to another row.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKitViews
import XCTest
@testable import ThemedControls

@MainActor final class SelectedRowReuseTests: XCTestCase {
    nonisolated private static let blue = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
    nonisolated private static let green = NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)
    nonisolated private static let orange = NSColor(srgbRed: 1, green: 0.5, blue: 0, alpha: 1)

    private struct Marked: ControlPalette {
        var isDark: Bool { true }
        var accent: NSColor { .yellow }
        var foreground: NSColor { .white }
        var selection: NSColor { .red }
        var sidebarSelectionText: NSColor? { SelectedRowReuseTests.blue }
        var sidebarBackground: NSColor { .black }
        var sidebarText: NSColor { .gray }
        var statusText: NSColor { .gray }
        var border: NSColor { .gray }
        var rowSeparator: NSColor { .gray }
        var mutedText: NSColor { .gray }
        var statusBackground: NSColor { .black }
        var smallFont: NSFont { .systemFont(ofSize: 9) }
        func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor { .darkGray }
    }

    private final class Cell: SelectedRowCellView {
        let name = NSTextField(labelWithString: "")
        init() {
            super.init(frame: .zero)
            addSubview(name)
        }
        @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }
    }

    /// Three rows, each name in the colour `colours` gives its row, rows and cells through the table's reuse queue.
    @MainActor private final class Source: NSObject, NSTableViewDataSource, NSTableViewDelegate {
        var colours: [NSColor]
        init(colours: [NSColor]) { self.colours = colours }
        func numberOfRows(in tableView: NSTableView) -> Int { colours.count }
        func tableView(_ table: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
            table.reusableView { ThemedPlainRowView(accentBar: 2, surface: .sidebar) }
        }
        func tableView(_ table: NSTableView, viewFor column: NSTableColumn?, row: Int) -> NSView? {
            let cell = table.reusableView { Cell() }
            cell.name.stringValue = "row \(row)"
            cell.name.textColor = colours[row]
            return cell
        }
    }

    private var window: NSWindow!
    private var table: NSTableView!
    private var source: Source!

    override func setUp() {
        super.setUp()
        ThemedControls.palette = Marked()
    }

    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    /// A table of three green names in a layer-backed window, as a host's is: there a view is asked to draw
    /// only when it, itself, needs to.
    private func build() {
        source = Source(colours: [Self.green, Self.green, Self.green])
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
        table = NSTableView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        table.addTableColumn(NSTableColumn(identifier: NSUserInterfaceItemIdentifier("name")))
        table.dataSource = source
        table.delegate = source
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        scroll.documentView = table
        window.contentView = scroll
        scroll.wantsLayer = true
        table.reloadData()
        show()
    }

    /// The end of a turn of the run loop: layout, then the display pass that asks each view that needs to draw.
    private func show() {
        table.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
    }

    private func cell(_ row: Int) -> Cell? { table.view(atColumn: 0, row: row, makeIfNecessary: true) as? Cell }
    private func name(_ row: Int) -> NSColor? { cell(row)?.name.textColor }

    /// A table reloading a row hands its cell back IN PLACE: the same cell, still on its selected row, asked to
    /// prepare for reuse and given its colours again. It wears the row's text by the next display, and the colour
    /// it is given back later is the new one.
    func testASelectedRowReloadedStillWearsTheRowsText() {
        build()
        table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
        show()
        XCTAssertEqual(name(1), Self.blue)
        XCTAssertEqual(name(0), Self.green)

        source.colours[1] = Self.orange
        table.reloadData(forRowIndexes: IndexSet(integer: 1), columnIndexes: IndexSet(integer: 0))
        show()
        XCTAssertEqual(name(1), Self.blue, "shown again while its row is selected")

        table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
        show()
        XCTAssertEqual(name(1), Self.orange, "its own colour back: the one it was last given")
        XCTAssertEqual(name(0), Self.blue)
    }

    /// A whole reload deals the cells out again, the selected row's among them: no row keeps another's colour,
    /// and the selected row wears its text.
    func testAWholeReloadLeavesNoRowInAnothersColour() {
        build()
        source.colours = [Self.green, Self.orange, Self.green]
        table.reloadData()
        table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
        show()
        XCTAssertEqual(name(1), Self.blue)
        table.reloadData()
        show()
        table.selectRowIndexes(IndexSet(integer: 1), byExtendingSelection: false)
        show()
        XCTAssertEqual([name(0), name(1), name(2)], [Self.green, Self.blue, Self.green])
        table.deselectAll(nil)
        show()
        XCTAssertEqual([name(0), name(1), name(2)], [Self.green, Self.orange, Self.green])
    }
}
