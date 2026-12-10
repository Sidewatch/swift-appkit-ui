//
//  HangingIndentTextContainer.swift
//  AppKitViews
//
//  A TextKit 1 text container whose wrapped rows start where their line's text does.
//
//  Created by David Sherlock on 12/10/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A TextKit 1 text container that indents the rows a long line wraps onto, by an amount its
/// owner answers per row: a code line's own indentation, a list item's text column.
///
/// A paragraph style's `headIndent` does the same for one fixed amount, and a different amount
/// per line would need a style on every line of the storage. This asks at layout time instead,
/// so nothing is stored, nothing is kept in step with edits, and a line laid out again after its
/// indentation changed is asked again. A paragraph's `headIndent` still applies, on top.
public final class HangingIndentTextContainer: NSTextContainer {

    /// The indent, in points, of the row that starts at the given character index: zero for the
    /// first row of a line, the line's hanging indent for a row it wrapped onto. Nil indents
    /// nothing, and the container is the plain rectangle TextKit lays out fastest.
    ///
    /// synchronous: called during layout, once per row, so it must be cheap (a line-start lookup
    /// and a short scan, never a walk back through a long line). Setting it lays the text out again.
    public var continuationIndent: ((_ characterIndex: Int) -> CGFloat)? {
        didSet { continuationIndentDidChange() }
    }

    /// Lays the container's text out again. For an owner whose answers have changed (a setting, a
    /// document's language), which the container cannot see: rows already laid out keep the indent
    /// they were given until something asks again.
    public func continuationIndentDidChange() {
        layoutManager?.textContainerChangedGeometry(self)
    }

    /// The most of the container's width an indent may take, so a deeply indented line keeps room
    /// to wrap in.
    public var maximumIndentShare: CGFloat = 0.5

    /// With no indent to give, this is the plain rectangle and TextKit need not ask per row.
    /// `NSTextContainer` answers false for any subclass, so the answer is made here.
    override public var isSimpleRectangularTextContainer: Bool {
        continuationIndent == nil && exclusionPaths.isEmpty
    }

    override public func lineFragmentRect(
        forProposedRect proposedRect: NSRect, at characterIndex: Int, writingDirection baseWritingDirection: NSWritingDirection,
        remaining remainingRect: UnsafeMutablePointer<NSRect>?
    ) -> NSRect {
        var rect = super.lineFragmentRect(
            forProposedRect: proposedRect, at: characterIndex, writingDirection: baseWritingDirection, remaining: remainingRect)
        // A right-to-left line hangs from the other edge; it is left as the container lays it out.
        guard let continuationIndent, baseWritingDirection != .rightToLeft, rect.width > 0 else { return rect }
        let indent = min(continuationIndent(characterIndex), (rect.width * maximumIndentShare).rounded(.down))
        guard indent > 0 else { return rect }
        rect.origin.x += indent
        rect.size.width -= indent
        return rect
    }
}
