//
//  SelectedRowCellView.swift
//  ThemedControls
//
//  A table cell that wears a selected row's text colour over its labels and symbols.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A table cell that wears a selected row's text colour over its labels and symbols.
///
/// In a `ThemedRowView` on a surface whose palette names a selected-row text, everything in the cell wears
/// that colour while the row is selected, each label and symbol at its own opacity, and gets its own back
/// after. A cell that leaves its row has its own colours back before anything else happens to it: taken off
/// the row, handed out again by its table, or gone from the window inside a row the table dropped. So a
/// cell shown for another item starts clean, whatever pool it came from. Only a cell given new colours while
/// it STAYS on a selected row calls ``colorsDidChange()``.
open class SelectedRowCellView: NSTableCellView, SelectedRowColoring {
    private let rowTint = SelectedRowTint()

    public var selectedRowText: NSColor? {
        didSet {
            if oldValue == nil, selectedRowText != nil { rowTint.capture(in: self) }
            rowTint.apply(selectedRowText)
        }
    }

    /// Tells the cell its labels and symbols were given new colours of their own while it is on a row: they
    /// are what it gives back, and they go under the selected row's colour at once while the row is selected.
    public func colorsDidChange() { rowTint.capture(in: self) }

    /// A table reloading a row hands its cell back in place, still on its row: the cell drops the row's colour
    /// before its new ones are set, and has the row tell it again when it next draws.
    open override func prepareForReuse() {
        super.prepareForReuse()
        selectedRowText = nil
        superview?.needsDisplay = true
    }

    open override func viewDidMoveToSuperview() {
        super.viewDidMoveToSuperview()
        if superview == nil { selectedRowText = nil }
    }

    open override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil { selectedRowText = nil }
    }
}
