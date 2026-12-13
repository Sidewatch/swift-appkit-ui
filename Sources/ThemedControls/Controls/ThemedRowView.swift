//
//  ThemedRowView.swift
//  ThemedControls
//
//  The themed table-row selection every list draws, in one place.
//
//  Created by David Sherlock on 8/5/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import AppKitViews

/// A table row that paints the palette's selection style, with an optional leading accent bar,
/// so every list selects the same way. Open for subclasses that add behaviour (hover tracking).
open class ThemedRowView: NSTableRowView {

    /// Width of the leading accent bar; 0 draws none. 22-pt outline rows use 2 pt so the bar stays
    /// proportionate, taller list rows 3 pt.
    public let accentBar: CGFloat

    /// Whether the row draws its own bottom hairline, and inside an `InnerGridTableView` that table's column
    /// dividers, in the palette's row separator. Use it instead of `gridStyleMask`'s horizontal lines: since
    /// macOS 27.2 AppKit draws those as separator views of its own, in plain black or white at 10%, whatever
    /// the table's `gridColor`, so a themed table's lines never take the theme.
    public var drawsSeparator: Bool { didSet { needsDisplay = true } }

    /// The surface the row's list stands on, which names the colours a selected row wears.
    public let surface: ThemedRowSurface

    /// Creates a row with a leading accent bar `accentBar` points wide (0 for none), drawing its own separator
    /// when `drawsSeparator` (set the table's `gridStyleMask` to none then), for a list on `surface`.
    public init(accentBar: CGFloat = 0, drawsSeparator: Bool = false, surface: ThemedRowSurface = .page) {
        self.accentBar = accentBar
        self.drawsSeparator = drawsSeparator
        self.surface = surface
        super.init(frame: .zero)
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }

    /// The fill behind the row while it is selected: the palette's selection for its surface.
    public var selectionFill: NSColor {
        surface == .sidebar ? ThemedControls.palette.sidebarSelection : ThemedControls.palette.selection
    }

    /// What the row's text and symbols wear now: the palette's selected-row text for the row's surface while the
    /// row is selected and the palette names one, nil while every cell keeps its own colours.
    public var selectedRowText: NSColor? {
        guard isSelected else { return nil }
        return surface == .sidebar ? ThemedControls.palette.sidebarSelectionText : ThemedControls.palette.selectionText
    }

    open override var isSelected: Bool { didSet { tellCells() } }

    open override func didAddSubview(_ subview: NSView) {
        super.didAddSubview(subview)
        tell(subview)
    }

    /// A palette that changes under a selected row reaches its cells the next time the row draws.
    open override func viewWillDraw() {
        super.viewWillDraw()
        tellCells()
    }

    private func tellCells() { subviews.forEach(tell) }

    /// Hands a cell that repaints for a selected row the colour to wear, when it is not wearing it already.
    private func tell(_ view: NSView) {
        guard let cell = view as? SelectedRowColoring else { return }
        let tint = selectedRowText
        if cell.selectedRowText != tint { cell.selectedRowText = tint }
    }

    open override func drawSelection(in dirtyRect: NSRect) {
        guard isSelected else { return }
        selectionFill.setFill()
        bounds.fill()
        guard accentBar > 0 else { return }
        ThemedControls.palette.accent.withAlphaComponent(0.8).setFill()
        NSRect(x: 0, y: 0, width: accentBar, height: bounds.height).fill()
    }

    /// Emphasized, so every list built on this inverts its labels the same way; plain under a selected-row
    /// text, which the cells wear themselves (AppKit paints every symbol of an emphasized row white).
    open override var interiorBackgroundStyle: NSView.BackgroundStyle { selectedRowText == nil ? .emphasized : .normal }

    /// The row as AppKit draws it, then its separator lines on top, so a selected row keeps them as the
    /// grid's lines were kept.
    open override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard drawsSeparator else { return }
        let grid = enclosingTable as? InnerGridTableView
        (grid?.dividerColor ?? ThemedControls.palette.rowSeparator).setFill()
        NSRect(x: 0, y: isFlipped ? bounds.maxY - 1 : 0, width: bounds.width, height: 1).fill()
        for x in grid?.dividerXs ?? [] {
            NSRect(x: x - frame.minX, y: 0, width: 1, height: bounds.height).fill()
        }
    }

    /// The table this row belongs to: its nearest table ancestor.
    private var enclosingTable: NSTableView? {
        var view = superview
        while let current = view, !(current is NSTableView) { view = current.superview }
        return view as? NSTableView
    }
}

/// `ThemedRowView` that reports emphasized interior styling only while SELECTED. For lists whose
/// cells set explicit theme colours on their labels: macOS 26 forces such labels white under
/// unconditional emphasis.
open class ThemedSelectionRowView: ThemedRowView {
    open override var interiorBackgroundStyle: NSView.BackgroundStyle {
        isSelected && selectedRowText == nil ? .emphasized : .normal
    }
}

/// `ThemedRowView` that is never emphasized, selected or not. For lists whose cells colour their
/// own text AND symbols: AppKit draws every template symbol white in an emphasized row whatever
/// its tint, and the themed selection is a subtle fill, so a white symbol on it is lost.
open class ThemedPlainRowView: ThemedRowView {
    open override var interiorBackgroundStyle: NSView.BackgroundStyle { .normal }
}

/// A group header as a full-width BAND — a lift of the sidebar surface with a hairline above and
/// below. Opaque on purpose: group rows float over scrolled content, which must not show through.
public final class ThemedGroupRowView: NSTableRowView {
    public override func drawBackground(in dirtyRect: NSRect) {
        ThemedControls.palette.sidebarBackground.setFill()
        bounds.fill()
        ThemedControls.palette.sidebarBackground.blended(
            ThemedControls.palette.isDark ? 0.06 : 0.035, toward: ThemedControls.palette.foreground
        ).setFill()
        bounds.fill()
        ThemedControls.palette.rowSeparator.setFill()
        NSRect(x: 0, y: 0, width: bounds.width, height: 1).fill()
        NSRect(x: 0, y: bounds.height - 1, width: bounds.width, height: 1).fill()
    }
}
