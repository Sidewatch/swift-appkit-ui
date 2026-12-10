//
//  SelectedRowTint.swift
//  ThemedControls
//
//  Paints one colour over a cell's labels and symbols while its row is selected, and puts theirs back.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// Paints one colour over a cell's labels and symbols while its row is selected, and puts theirs back.
///
/// A cell calls ``capture(in:)`` when it has set its colours and forwards its `selectedRowText` to
/// ``apply(_:)``. Each label and symbol keeps its own opacity under the tint, so what was dim stays dim.
/// A label written as an attributed string keeps the colours its runs name: such a cell rebuilds its string.
@MainActor public final class SelectedRowTint {
    /// A label, symbol or button of the cell: the colour of its own, and what the tint last put on it.
    private struct Part {
        let view: NSView
        var own: NSColor?
        var shown: NSColor?
    }

    private var parts: [Part] = []
    /// The tint on show; nil while every colour is the cell's own.
    public private(set) var tint: NSColor?

    /// Creates a tint with nothing captured.
    public init() {}

    /// Records the colour of every label, symbol and button under `root`, then paints the tint on show over
    /// them. Call it when the cell has set its colours. A part still wearing what the tint gave it keeps the
    /// colour of its own it had; one given a colour since has that one.
    public func capture(in root: NSView) {
        let before = parts
        parts = []
        collect(root, before: before)
        paint()
    }

    /// Paints `tint` over everything captured, or with nil puts every colour back.
    public func apply(_ tint: NSColor?) {
        guard tint != self.tint else { return }
        self.tint = tint
        paint()
    }

    /// `own` as it shows under `tint`: the tint at `own`'s opacity, or `own` with no tint.
    public static func color(_ own: NSColor?, under tint: NSColor?) -> NSColor? {
        guard let tint else { return own }
        guard let own else { return tint }
        return tint.withAlphaComponent(tint.alphaComponent * own.alphaComponent)
    }

    private func collect(_ view: NSView, before: [Part]) {
        if Self.isColored(view) {
            let current = Self.color(of: view)
            if let known = before.first(where: { $0.view === view }), let shown = known.shown, shown == current {
                parts.append(Part(view: view, own: known.own, shown: nil))
            } else {
                parts.append(Part(view: view, own: current, shown: nil))
            }
        }
        view.subviews.forEach { collect($0, before: before) }
    }

    private func paint() {
        for index in parts.indices {
            let color = Self.color(parts[index].own, under: tint)
            Self.set(color, on: parts[index].view)
            parts[index].shown = tint == nil ? nil : color
        }
    }

    private static func isColored(_ view: NSView) -> Bool { view is NSTextField || view is NSImageView || view is NSButton }

    private static func color(of view: NSView) -> NSColor? {
        switch view {
        case let label as NSTextField: return label.textColor
        case let symbol as NSImageView: return symbol.contentTintColor
        case let button as NSButton: return button.contentTintColor
        default: return nil
        }
    }

    private static func set(_ color: NSColor?, on view: NSView) {
        switch view {
        case let label as NSTextField: label.textColor = color
        case let symbol as NSImageView: symbol.contentTintColor = color
        case let button as NSButton: button.contentTintColor = color
        default: break
        }
    }
}
