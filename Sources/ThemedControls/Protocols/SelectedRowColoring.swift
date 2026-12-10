//
//  SelectedRowColoring.swift
//  ThemedControls
//
//  A cell that repaints its text and symbols while its row is selected.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A cell that repaints its text and symbols while its row is selected.
///
/// A `ThemedRowView` hands every such cell the colour to wear when the cell joins it, when its selection
/// changes and when the palette does. A cell that sets its colours in one place keeps a ``SelectedRowTint``
/// and forwards to it.
@MainActor public protocol SelectedRowColoring: AnyObject {
    /// What everything in the cell wears while its row is selected; nil while it is not selected, or where the
    /// palette names no selected-row text and the cell keeps its own colours.
    var selectedRowText: NSColor? { get set }
}
