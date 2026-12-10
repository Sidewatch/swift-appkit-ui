//
//  TintedSplitView.swift
//  AppKitViews
//
//  A split view whose thin divider is a colour the host names.
//
//  Created by David Sherlock on 12/11/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A split view whose thin divider is a colour the host names.
///
/// NSSplitView keeps a thin divider as a layer of its own, one point wide, and asks `dividerColor` for that
/// layer's colour when it makes one. So this class answers with ``dividerTint``, and gives the tint to the
/// layers AppKit has already made when it changes. It does not draw the divider itself: a class that
/// overrides `drawDivider(in:)` is given a backing store the size of the whole split view to draw one line into.
open class TintedSplitView: NSSplitView {
    /// The colour the dividers wear; nil for the system's own. It may be translucent, and a clear one hides
    /// the line while the divider still drags.
    public var dividerTint: NSColor? {
        didSet { if dividerTint != oldValue { paintDividers() } }
    }

    open override var dividerColor: NSColor { dividerTint ?? super.dividerColor }

    /// The layers AppKit keeps for the dividers: the split view's own, coloured, and no pane's.
    var dividerLayers: [CALayer] {
        (layer?.sublayers ?? []).filter { candidate in
            candidate.delegate === self && candidate.backgroundColor != nil && !subviews.contains { $0.layer === candidate }
        }
    }

    /// Gives every divider layer AppKit has made the colour the dividers wear now, read under the view's own
    /// appearance.
    private func paintDividers() {
        let colour = dividerColor
        var resolved: CGColor?
        effectiveAppearance.performAsCurrentDrawingAppearance { resolved = colour.cgColor }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for divider in dividerLayers { divider.backgroundColor = resolved }
        CATransaction.commit()
    }
}
