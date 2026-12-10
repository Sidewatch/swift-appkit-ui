//
//  ThemedRowSurface.swift
//  ThemedControls
//
//  The surface a list stands on, which names the colours its selected row wears.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

/// The surface a list stands on, which names the colours its selected row wears.
public enum ThemedRowSurface: Sendable {
    /// The page: results, pickers, tables in the editor area. A selected row is the palette's `selection`.
    case page
    /// The sidebar: a selected row is the palette's `sidebarSelection`, its text the palette's
    /// `sidebarSelectionText` where it has one.
    case sidebar
}
