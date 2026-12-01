//
//  InnerGridTableView.swift
//  ThemedControls
//
//  A table whose grid lines fall BETWEEN columns, never on its own outer edges.
//
//  Created by David Sherlock on 9/25/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A table whose vertical grid lines are dividers between columns, not a frame around them.
///
/// `solidVerticalGridLineMask` also rules the table's outer edges, where nothing is divided; and since
/// macOS 27.2 AppKit draws any grid line as a separator view of its own in plain black or white, whatever
/// `gridColor` says. So this table draws no grid: set `gridStyleMask = []` and give it `ThemedRowView`s with
/// `drawsSeparator`, which draw each row's bottom hairline and a divider on the trailing edge of every column
/// BUT the last (``dividerXs``), matching `ThemedTableHeaderCell`'s dividers, in ``dividerColor``.
public final class InnerGridTableView: NSTableView {
    /// The colour of the lines its rows draw; the palette's row separator by default.
    public var dividerColor: NSColor?

    /// The x of every column divider, in the table's coordinates: the trailing edge of each column but the last.
    public var dividerXs: [CGFloat] {
        guard tableColumns.count > 1 else { return [] }
        return (0..<(tableColumns.count - 1)).map { rect(ofColumn: $0).maxX - 1 }
    }
}
