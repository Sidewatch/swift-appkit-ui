//
//  RecyclingOutlineViewTests.swift
//  AppKitViewsTests
//
//  An outline reloaded again and again keeps a screenful of disclosure buttons, and no row loses
//  its own to another.
//
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import AppKit
@testable import AppKitViews

@MainActor final class RecyclingOutlineViewTests: XCTestCase {
    /// A plain outline that remembers, weakly, every disclosure button AppKit builds for it.
    private final class CountingOutlineView: NSOutlineView {
        struct Weak { weak var view: NSView? }
        var buttons: [Weak] = []
        override func makeView(withIdentifier identifier: NSUserInterfaceItemIdentifier, owner: Any?) -> NSView? {
            let made = super.makeView(withIdentifier: identifier, owner: owner)
            if identifier == NSOutlineView.disclosureButtonIdentifier, let made { buttons.append(Weak(view: made)) }
            return made
        }
        var alive: Int { buttons.filter { $0.view != nil }.count }
    }

    /// A fresh tree each generation, as a host's rebuilt model is: 8 expandable roots of 4.
    private final class Source: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
        final class Node {
            let children: [Node]
            init(_ children: [Node] = []) { self.children = children }
        }
        var roots: [Node] = []
        func regenerate() { roots = (0..<8).map { _ in Node((0..<4).map { _ in Node() }) } }

        func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
            (item as? Node)?.children.count ?? roots.count
        }
        func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
            (item as? Node)?.children[index] ?? roots[index]
        }
        func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool {
            !((item as? Node)?.children.isEmpty ?? true)
        }
        func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
            outlineView.reusableView { NSTextField(labelWithString: "node") }
        }
    }

    private func host(_ outline: NSOutlineView, _ source: Source) -> NSWindow {
        let column = NSTableColumn(identifier: .init("name"))
        outline.addTableColumn(column)
        outline.outlineTableColumn = column
        outline.headerView = nil
        outline.dataSource = source
        outline.delegate = source
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        let scroll = NSScrollView(frame: window.contentView!.bounds)
        scroll.documentView = outline
        window.contentView?.addSubview(scroll)
        source.regenerate()
        outline.reloadData()
        window.layoutIfNeeded()
        return window
    }

    /// Lets the outline place its rows, as the run loop does between events: a reload only
    /// marks the content stale.
    private func settle(_ outline: NSOutlineView) {
        outline.window?.layoutIfNeeded()
        outline.window?.displayIfNeeded()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.002))
    }

    private func reload(_ outline: NSOutlineView, _ source: Source, times: Int, expand: Bool) {
        for _ in 0..<times {
            autoreleasepool {
                source.regenerate()
                outline.reloadData()
                if expand { outline.expandItem(nil, expandChildren: true) }
                settle(outline)
            }
        }
    }

    /// The leak this exists for: 200 reloads build a screenful of disclosure buttons, not one per
    /// expandable row per reload. Fails against an outline that does not hand its buttons back.
    func testReloadsBuildAScreenfulOfDisclosureButtons() {
        let outline = RecyclingOutlineView(frame: NSRect(x: 0, y: 0, width: 300, height: 600))
        let source = Source()
        let window = host(outline, source)
        reload(outline, source, times: 200, expand: true)
        XCTAssertEqual(outline.numberOfRows, 8 + 32, "the tree is open")
        XCTAssertGreaterThan(outline.outlineButtonsBuilt, 0, "the rig shows disclosure buttons")
        XCTAssertLessThanOrEqual(
            outline.outlineButtonsBuilt, 24, "disclosure buttons built over 200 reloads: \(outline.outlineButtonsBuilt)")
        withExtendedLifetime(window) {}
    }

    /// The rig reproduces the leak, so the test above can fail: a plain outline keeps every
    /// disclosure button it ever built.
    func testAPlainOutlineKeepsEveryDisclosureButton() {
        let outline = CountingOutlineView(frame: NSRect(x: 0, y: 0, width: 300, height: 600))
        let source = Source()
        let window = host(outline, source)
        reload(outline, source, times: 200, expand: false)
        XCTAssertGreaterThan(
            outline.alive, 8 * 100, "AppKit no longer keeps an outline's old disclosure buttons; the subclass's reason is gone")
        withExtendedLifetime(window) {}
    }

    /// A tree whose first rows are mostly leaves and whose later rows are all folders, so a scroll
    /// from one to the other needs more disclosure buttons than the outline has built.
    private final class MixedSource: NSObject, NSOutlineViewDataSource, NSOutlineViewDelegate {
        final class Node {
            let children: [Node]
            let isFolder: Bool
            init(folder: Bool, _ children: [Node] = []) {
                isFolder = folder
                self.children = children
            }
        }
        /// 120 rows with a folder every sixth, then 120 folders; every folder holds 12 folders.
        let roots: [Node] = (0..<240).map { index in
            index < 120 && index % 6 != 0
                ? Node(folder: false) : Node(folder: true, (0..<12).map { _ in Node(folder: true, [Node(folder: false)]) })
        }
        func outlineView(_ outlineView: NSOutlineView, numberOfChildrenOfItem item: Any?) -> Int {
            (item as? Node)?.children.count ?? roots.count
        }
        func outlineView(_ outlineView: NSOutlineView, child index: Int, ofItem item: Any?) -> Any {
            (item as? Node)?.children[index] ?? roots[index]
        }
        func outlineView(_ outlineView: NSOutlineView, isItemExpandable item: Any) -> Bool { (item as? Node)?.isFolder ?? false }
        func outlineView(_ outlineView: NSOutlineView, viewFor tableColumn: NSTableColumn?, item: Any) -> NSView? {
            outlineView.reusableView { NSTextField(labelWithString: "node") }
        }
        func outlineView(_ outlineView: NSOutlineView, rowViewForItem item: Any) -> NSTableRowView? {
            outlineView.reusableView { NSTableRowView() }
        }
    }

    /// The folder rows on screen that show no disclosure button of their own.
    private func rowsWithoutAChevron(_ outline: NSOutlineView) -> [Int] {
        var owners: [ObjectIdentifier: Int] = [:]
        var bare: [Int] = []
        let visible = outline.rows(in: outline.visibleRect)
        for row in visible.location..<NSMaxRange(visible) {
            guard let item = outline.item(atRow: row), outline.isExpandable(item) else { continue }
            let buttons =
                outline.rowView(atRow: row, makeIfNecessary: false)?.subviews.filter {
                    $0.identifier == NSOutlineView.disclosureButtonIdentifier && !$0.isHidden
                } ?? []
            if buttons.count != 1 || owners.updateValue(row, forKey: ObjectIdentifier(buttons[0])) != nil { bare.append(row) }
        }
        return bare
    }

    /// One action as the event loop runs it: its own autorelease pool, then the rows placed.
    private func act(_ outline: NSOutlineView, _ action: () -> Void) {
        autoreleasepool {
            action()
            settle(outline)
        }
    }

    /// Rows scrolled away hand their buttons to AppKit's own pool as well as to this outline's, so
    /// AppKit's pool lists buttons this outline has since put in other rows. Asked for one more
    /// than the outline has spare, AppKit answers with one of those, and placing it would take the
    /// chevron out of the row it is in. Fails against an outline that takes AppKit's answer as it comes.
    func testARowKeepsItsChevronWhenMoreFoldersComeOnScreen() {
        let outline = RecyclingOutlineView(frame: NSRect(x: 0, y: 0, width: 300, height: 600))
        let source = MixedSource()
        let column = NSTableColumn(identifier: .init("name"))
        outline.addTableColumn(column)
        outline.outlineTableColumn = column
        outline.headerView = nil
        outline.dataSource = source
        outline.delegate = source
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        let scroll = NSScrollView(frame: window.contentView!.bounds)
        scroll.documentView = outline
        window.contentView?.addSubview(scroll)
        act(outline) { outline.reloadData() }
        XCTAssertEqual(rowsWithoutAChevron(outline), [], "the first screen")

        // Through the rows that are mostly leaves: each screen's few buttons come from the last one's.
        for step in 1...6 {
            act(outline) { outline.scroll(NSPoint(x: 0, y: CGFloat(step) * 400)) }
            XCTAssertEqual(rowsWithoutAChevron(outline), [], "scrolled to \(step * 400)")
        }
        // Into the rows that are all folders, a little at a time, as a trackpad does.
        let folders = outline.rect(ofRow: 120).minY
        for step in 0...20 {
            act(outline) { outline.scroll(NSPoint(x: 0, y: folders - 500 + CGFloat(step) * 60)) }
            XCTAssertEqual(rowsWithoutAChevron(outline), [], "scrolling into the folders, step \(step)")
        }
        // A folder opened onto a screenful of folders.
        let top = outline.rows(in: outline.visibleRect).location + 2
        act(outline) { outline.expandItem(outline.item(atRow: top)) }
        XCTAssertEqual(rowsWithoutAChevron(outline), [], "a folder of folders opened")
        act(outline) { outline.collapseItem(outline.item(atRow: top)) }
        act(outline) { outline.scroll(.zero) }
        act(outline) { outline.expandItem(outline.item(atRow: 0)) }
        XCTAssertEqual(rowsWithoutAChevron(outline), [], "back at the top, the first folder opened")
        XCTAssertGreaterThan(
            outline.outlineButtonsPassedOver, 0, "AppKit no longer answers with a button that is in a row; this rig proves nothing now")
        withExtendedLifetime(window) {}
    }

    /// A reused button still opens and closes its row.
    func testAReusedDisclosureButtonStillTogglesItsRow() throws {
        let outline = RecyclingOutlineView(frame: NSRect(x: 0, y: 0, width: 300, height: 600))
        let source = Source()
        let window = host(outline, source)
        reload(outline, source, times: 20, expand: false)
        let first = try XCTUnwrap(outline.item(atRow: 0))
        let button = try XCTUnwrap(
            outline.rowView(atRow: 0, makeIfNecessary: false)?.subviews.first { $0.identifier == NSOutlineView.disclosureButtonIdentifier }
                as? NSButton, "row 0 shows a disclosure button")
        button.performClick(nil)
        XCTAssertTrue(outline.isItemExpanded(first), "clicking the reused button opens the row")
        button.performClick(nil)
        XCTAssertFalse(outline.isItemExpanded(first), "and closes it again")
        withExtendedLifetime(window) {}
    }
}
