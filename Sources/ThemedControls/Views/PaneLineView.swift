//
//  PaneLineView.swift
//  ThemedControls
//
//  The line between two panes a host lays out by hand: the palette's pane divider over the page it lies on.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import AppKitViews

/// The line between two panes, for a seam a host lays out itself (a split view's own divider is AppKitViews'
/// `TintedSplitView`). It paints `palette.paneDivider` over `backdrop`, the page the two panes stand on: the
/// divider may be translucent, and what lies under a line placed by hand is whatever its host happens to draw
/// there, so the line is told what it lies on. A clear divider shows the backdrop alone, which hides the line.
///
/// The host gives it its place and its 1 pt of width or height. It reads the palette as it paints and repaints on
/// `ThemedControls.paletteDidChange`; it keeps no backing store.
public final class PaneLineView: NSView {
    /// The page under the line, read each time the line paints. Nil leaves the divider as the palette gives it,
    /// over whatever is behind the view.
    public var backdrop: () -> NSColor? {
        didSet { needsDisplay = true }
    }

    /// A line over `backdrop`.
    public init(backdrop: @escaping () -> NSColor? = { nil }) {
        self.backdrop = backdrop
        super.init(frame: .zero)
        wantsLayer = true
        NotificationCenter.default.addObserver(
            self, selector: #selector(paletteChanged), name: ThemedControls.paletteDidChange, object: nil)
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }
    deinit { NotificationCenter.default.removeObserver(self) }

    /// What the line paints: the palette's pane divider laid over the backdrop, opaque where there is one.
    public var lineColor: NSColor {
        let divider = ThemedControls.palette.paneDivider
        guard let page = backdrop() else { return divider }
        return divider.composited(over: page)
    }

    public nonisolated override var wantsUpdateLayer: Bool { true }

    public override func updateLayer() {
        layer?.backgroundColor = lineColor.cgColor
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    @objc private func paletteChanged() { needsDisplay = true }
}
