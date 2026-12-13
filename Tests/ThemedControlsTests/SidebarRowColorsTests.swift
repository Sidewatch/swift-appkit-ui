//
//  SidebarRowColorsTests.swift
//  ThemedControlsTests
//
//  A selected row wears its surface's selection, and tells its cells what a selected sidebar row's text wears.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import ThemedControls

@MainActor final class SidebarRowColorsTests: XCTestCase {
    /// A palette whose three selection colours are told apart at a glance.
    private struct Marked: ControlPalette {
        var text: NSColor? = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
        var isDark: Bool { true }
        var accent: NSColor { NSColor(srgbRed: 1, green: 1, blue: 0, alpha: 1) }
        var foreground: NSColor { .white }
        var selection: NSColor { NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1) }
        var sidebarSelection: NSColor { NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1) }
        var sidebarSelectionText: NSColor? { text }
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

    /// A palette written before the sidebar's colours existed.
    private struct Older: ControlPalette {
        var isDark: Bool { true }
        var accent: NSColor { NSColor(srgbRed: 1, green: 1, blue: 0, alpha: 1) }
        var foreground: NSColor { .white }
        var selection: NSColor { NSColor(srgbRed: 1, green: 0, blue: 0, alpha: 1) }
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

    private final class Cell: NSView, SelectedRowColoring {
        var told = 0
        var selectedRowText: NSColor? { didSet { told += 1 } }
    }

    override func setUp() {
        super.setUp()
        ThemedControls.palette = Marked()
    }

    override func tearDown() {
        ThemedControls.palette = SystemPalette()
        super.tearDown()
    }

    /// The colour a selected row paints at its middle and on its leading bar.
    private func painted(_ row: ThemedRowView) throws -> (middle: [Int], bar: [Int]) {
        row.frame = NSRect(x: 0, y: 0, width: 40, height: 20)
        row.isSelected = true
        let rep = try XCTUnwrap(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 40, pixelsHigh: 20, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        row.drawSelection(in: row.bounds)
        NSGraphicsContext.restoreGraphicsState()
        func channels(_ x: Int) throws -> [Int] {
            let colour = try XCTUnwrap(rep.colorAt(x: x, y: 10))
            return [colour.redComponent, colour.greenComponent, colour.blueComponent].map { Int(($0 * 255).rounded()) }
        }
        return (try channels(20), try channels(1))
    }

    func testASelectedRowIsItsSurfacesSelection() throws {
        XCTAssertEqual(try painted(ThemedRowView(accentBar: 0)).middle, [255, 0, 0], "a list on the page")
        XCTAssertEqual(try painted(ThemedRowView(accentBar: 0, surface: .sidebar)).middle, [0, 255, 0], "a list on the sidebar")
        XCTAssertEqual(ThemedRowView().surface, .page, "the page unless the list says otherwise")
        for row in [ThemedPlainRowView(accentBar: 3, surface: .sidebar), ThemedSelectionRowView(accentBar: 3, surface: .sidebar)] {
            let drawn = try painted(row)
            XCTAssertEqual(drawn.middle, [0, 255, 0], "\(type(of: row))")
            XCTAssertNotEqual(drawn.bar, drawn.middle, "the accent bar still leads the row")
        }
        // A host that names no sidebar selection selects alike everywhere.
        ThemedControls.palette = Older()
        XCTAssertEqual(try painted(ThemedRowView(accentBar: 0, surface: .sidebar)).middle, [255, 0, 0])
    }

    func testASelectedSidebarRowTellsItsCellsWhatToWear() {
        let blue = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
        let row = ThemedRowView(accentBar: 2, surface: .sidebar)
        let cell = Cell()
        row.addSubview(cell)
        XCTAssertNil(cell.selectedRowText, "nothing to wear while the row is not selected")
        row.isSelected = true
        XCTAssertEqual(cell.selectedRowText, blue)
        let told = cell.told
        row.isSelected = true
        row.viewWillDraw()
        XCTAssertEqual(cell.told, told, "a cell already wearing it is left alone")
        row.isSelected = false
        XCTAssertNil(cell.selectedRowText, "and its own colours come back")

        // A cell that joins a selected row is told at once; one on a page list never is.
        row.isSelected = true
        let late = Cell()
        row.addSubview(late)
        XCTAssertEqual(late.selectedRowText, blue)
        let page = ThemedRowView(accentBar: 2)
        let pageCell = Cell()
        page.addSubview(pageCell)
        page.isSelected = true
        XCTAssertNil(pageCell.selectedRowText)
        XCTAssertNil(page.selectedRowText)
    }

    /// A palette whose page selection names a text: a selected page row tells its cells, and stops emphasizing.
    private struct PageText: ControlPalette {
        var isDark: Bool { true }
        var accent: NSColor { NSColor(srgbRed: 1, green: 1, blue: 0, alpha: 1) }
        var foreground: NSColor { .white }
        var selection: NSColor { NSColor(srgbRed: 0.8, green: 1, blue: 0, alpha: 1) }
        var selectionText: NSColor? { .black }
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

    func testAPageRowWearsThePalettesSelectionTextWhereItNamesOne() {
        ThemedControls.palette = PageText()
        let row = ThemedRowView(accentBar: 3)
        let cell = Cell()
        row.addSubview(cell)
        row.isSelected = true
        XCTAssertEqual(cell.selectedRowText, .black)
        XCTAssertEqual(row.interiorBackgroundStyle, .normal, "a row whose cells repaint themselves is not emphasized")
        row.isSelected = false
        XCTAssertNil(cell.selectedRowText)
        let sidebar = ThemedRowView(surface: .sidebar)
        let sidebarCell = Cell()
        sidebar.addSubview(sidebarCell)
        sidebar.isSelected = true
        XCTAssertNil(sidebarCell.selectedRowText, "the sidebar keeps its own colour, which this palette leaves out")
    }

    func testAPaletteThatChangesReachesASelectedRowsCellsWhenItDraws() {
        let row = ThemedRowView(accentBar: 2, surface: .sidebar)
        let cell = Cell()
        row.addSubview(cell)
        row.isSelected = true
        ThemedControls.palette = Marked(text: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        row.viewWillDraw()
        XCTAssertEqual(cell.selectedRowText, NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        // A theme that names no selected-row text: the row keeps its own colours, selected or not.
        ThemedControls.palette = Marked(text: nil)
        row.viewWillDraw()
        XCTAssertNil(cell.selectedRowText)
        ThemedControls.palette = Older()
        row.viewWillDraw()
        XCTAssertNil(cell.selectedRowText)
    }

    /// The ready-made cell: its label and symbol wear the row's colour while selected and get theirs back, and
    /// a cell given new colours while selected shows them under the tint and gets the new ones back.
    func testTheReadyMadeCellWearsTheRowsColourAndGetsItsOwnBack() {
        let blue = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
        let own = NSColor(srgbRed: 1, green: 0.5, blue: 0, alpha: 0.5)
        let cell = SelectedRowCellView()
        let name = NSTextField(labelWithString: "name")
        name.textColor = own
        let symbol = NSImageView()
        symbol.contentTintColor = own.withAlphaComponent(1)
        cell.addSubview(name)
        cell.addSubview(symbol)
        let row = ThemedPlainRowView(accentBar: 3, surface: .sidebar)
        row.addSubview(cell)
        XCTAssertEqual(name.textColor, own)
        row.isSelected = true
        XCTAssertEqual(name.textColor, blue.withAlphaComponent(0.5))
        XCTAssertEqual(symbol.contentTintColor, blue)
        // Shown for another item while its row stays selected.
        let next = NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)
        name.textColor = next
        cell.colorsDidChange()
        XCTAssertEqual(name.textColor, blue)
        row.isSelected = false
        XCTAssertEqual(name.textColor, next)
        XCTAssertEqual(symbol.contentTintColor, own.withAlphaComponent(1))
        // On a list of the page the same cell keeps its colours, selected or not.
        let page = ThemedPlainRowView(accentBar: 3)
        page.addSubview(cell)
        page.isSelected = true
        XCTAssertEqual(name.textColor, next)
    }

    /// A cell on a selected sidebar row, its name green and now wearing the row's blue.
    private func selectedCell(in window: NSWindow? = nil) -> (row: ThemedPlainRowView, cell: SelectedRowCellView, name: NSTextField) {
        let cell = SelectedRowCellView()
        let name = NSTextField(labelWithString: "name")
        name.textColor = NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)
        cell.addSubview(name)
        let row = ThemedPlainRowView(accentBar: 3, surface: .sidebar)
        window?.contentView?.addSubview(row)
        row.addSubview(cell)
        row.isSelected = true
        XCTAssertEqual(name.textColor, NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
        return (row, cell, name)
    }

    /// A cell that leaves a selected row leaves in its own colours, so the row it is shown in next never inherits
    /// what the selected one gave it: taken off its row, handed out again by its table, or gone from the window
    /// inside a row the table dropped.
    func testACellLeavingASelectedRowHasItsOwnColoursBack() throws {
        let blue = NSColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)
        let green = NSColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)

        // Taken off its row.
        var (row, cell, name) = selectedCell()
        cell.removeFromSuperview()
        XCTAssertEqual(name.textColor, green)
        XCTAssertNil(cell.selectedRowText)
        // Shown for another item, whose own colour happens to be the one the selection gave: it is that item's.
        name.textColor = blue
        let other = ThemedPlainRowView(accentBar: 3, surface: .sidebar)
        other.addSubview(cell)
        XCTAssertEqual(name.textColor, blue)
        other.isSelected = true
        other.isSelected = false
        XCTAssertEqual(name.textColor, blue, "not the colour of the item the cell showed before")

        // Handed out again by its table, which never took it off the row it was on.
        (row, cell, name) = selectedCell()
        cell.prepareForReuse()
        XCTAssertEqual(name.textColor, green)
        XCTAssertNil(cell.selectedRowText)
        XCTAssertTrue(cell.superview === row)

        // Its row leaves the window with the cell still in it; back in the window, the row tells it again.
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: true)
        (row, cell, name) = selectedCell(in: window)
        row.removeFromSuperview()
        XCTAssertTrue(cell.superview === row)
        XCTAssertEqual(name.textColor, green)
        XCTAssertNil(cell.selectedRowText)
        try XCTUnwrap(window.contentView).addSubview(row)
        row.viewWillDraw()
        XCTAssertEqual(name.textColor, blue)
    }

    /// A row whose cells wear the selected-row text is never emphasized: AppKit would paint its symbols white.
    func testARowWearingSelectedRowTextIsNotEmphasized() {
        func styles(_ row: ThemedRowView) -> [NSView.BackgroundStyle] {
            row.isSelected = false
            let off = row.interiorBackgroundStyle
            row.isSelected = true
            return [off, row.interiorBackgroundStyle]
        }
        XCTAssertEqual(styles(ThemedRowView(surface: .sidebar)), [.emphasized, .normal])
        XCTAssertEqual(styles(ThemedSelectionRowView(surface: .sidebar)), [.normal, .normal])
        XCTAssertEqual(styles(ThemedPlainRowView(surface: .sidebar)), [.normal, .normal])
        // Where nothing repaints the text, each row is as it always was.
        XCTAssertEqual(styles(ThemedRowView()), [.emphasized, .emphasized])
        XCTAssertEqual(styles(ThemedSelectionRowView()), [.normal, .emphasized])
        ThemedControls.palette = Marked(text: nil)
        XCTAssertEqual(styles(ThemedRowView(surface: .sidebar)), [.emphasized, .emphasized])
        XCTAssertEqual(styles(ThemedSelectionRowView(surface: .sidebar)), [.normal, .emphasized])
    }
}
