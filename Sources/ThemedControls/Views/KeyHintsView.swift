//
//  KeyHintsView.swift
//  ThemedControls
//
//  A row of keyboard hints: each key in a small box, then what it does.
//
//  Created by David Sherlock on 12/13/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A row of keyboard hints, as a panel's footer shows them: `[↑][↓] Navigate  [↩] Open  [esc] Close`. Each key is
/// drawn in a small rounded box in the palette's colours, then its label in the muted text. Hints that do not fit
/// are left out from the end, whole, never cut; with ``alignsRight`` the row ends at the view's right edge.
public final class KeyHintsView: NSView {
    /// The hints, in the order they read.
    public var hints: [KeyHint] = [] {
        didSet {
            guard hints != oldValue else { return }
            invalidateIntrinsicContentSize()
            needsDisplay = true
        }
    }
    /// Whether the row ends at the right edge (true) or starts at the left.
    public var alignsRight = true { didSet { needsDisplay = true } }

    static let keyFont = NSFont.systemFont(ofSize: 10, weight: .medium)
    static let labelFont = NSFont.systemFont(ofSize: 11)
    static let keyHeight: CGFloat = 16
    static let keyPadding: CGFloat = 4
    static let keyGap: CGFloat = 3
    static let labelGap: CGFloat = 5
    static let hintGap: CGFloat = 14

    /// Where one hint's keys and label go, from the row's start.
    struct Placed: Equatable {
        var keys: [NSRect]
        var label: NSRect
        var maxX: CGFloat { label.maxX }
    }

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        NotificationCenter.default.addObserver(
            self, selector: #selector(paletteChanged), name: ThemedControls.paletteDidChange, object: nil)
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }

    isolated deinit { NotificationCenter.default.removeObserver(self) }

    @objc private func paletteChanged() { needsDisplay = true }

    public override var intrinsicContentSize: NSSize {
        NSSize(width: place(hints).last?.maxX ?? 0, height: Self.keyHeight + 2)
    }

    /// Every hint laid out from x = 0, centred on a row `keyHeight + 2` tall.
    func place(_ hints: [KeyHint]) -> [Placed] {
        var x: CGFloat = 0
        var out: [Placed] = []
        let y: CGFloat = 1
        for (i, hint) in hints.enumerated() {
            if i > 0 { x += Self.hintGap }
            var keys: [NSRect] = []
            for (k, key) in hint.keys.enumerated() {
                if k > 0 { x += Self.keyGap }
                let width = max(Self.keyHeight, ceil(Self.size(key, Self.keyFont).width) + Self.keyPadding * 2)
                keys.append(NSRect(x: x, y: y, width: width, height: Self.keyHeight))
                x += width
            }
            x += Self.labelGap
            let label = Self.size(hint.label, Self.labelFont)
            let labelRect = NSRect(
                x: x, y: y + (Self.keyHeight - ceil(label.height)) / 2, width: ceil(label.width), height: ceil(label.height))
            x = labelRect.maxX
            out.append(Placed(keys: keys, label: labelRect))
        }
        return out
    }

    /// The hints shown in a row `width` wide: as many whole ones from the start as fit.
    public func shownCount(in width: CGFloat) -> Int {
        place(hints).prefix { $0.maxX <= width + 0.5 }.count
    }

    /// The shown hints placed in the view: shifted to end at the right edge when ``alignsRight``.
    func placedInBounds() -> [Placed] {
        let shown = Array(place(hints).prefix(shownCount(in: bounds.width)))
        let shift = alignsRight ? bounds.width - (shown.last?.maxX ?? 0) : 0
        let y = (bounds.height - Self.keyHeight - 2) / 2
        return shown.map { p in
            Placed(keys: p.keys.map { $0.offsetBy(dx: shift, dy: y) }, label: p.label.offsetBy(dx: shift, dy: y))
        }
    }

    /// A key's box fill, its edge and its text; the label's text.
    var colors: (keyFill: NSColor, keyEdge: NSColor, keyText: NSColor, label: NSColor) {
        let palette = ThemedControls.palette
        return (palette.elevatedSurface(dark: 0.12, light: 0.06), palette.rowSeparator, palette.sidebarText, palette.mutedText)
    }

    public override func draw(_ dirtyRect: NSRect) {
        let c = colors
        let shown = hints.prefix(shownCount(in: bounds.width))
        for (hint, placed) in zip(shown, placedInBounds()) {
            for (key, rect) in zip(hint.keys, placed.keys) {
                let box = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 4, yRadius: 4)
                c.keyFill.setFill()
                box.fill()
                c.keyEdge.setStroke()
                box.lineWidth = 1
                box.stroke()
                let size = Self.size(key, Self.keyFont)
                let origin = NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2)
                (key as NSString).draw(at: origin, withAttributes: [.font: Self.keyFont, .foregroundColor: c.keyText])
            }
            (hint.label as NSString).draw(
                at: placed.label.origin, withAttributes: [.font: Self.labelFont, .foregroundColor: c.label])
        }
    }

    private static func size(_ text: String, _ font: NSFont) -> NSSize {
        (text as NSString).size(withAttributes: [.font: font])
    }

    // MARK: - Accessibility

    public override func isAccessibilityElement() -> Bool { true }
    public override func accessibilityRole() -> NSAccessibility.Role? { .staticText }
    public override func accessibilityValue() -> Any? {
        hints.prefix(shownCount(in: bounds.width)).map { "\($0.keys.joined(separator: " ")) \($0.label)" }.joined(separator: ", ")
    }
}
