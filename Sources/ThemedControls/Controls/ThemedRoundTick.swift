//
//  ThemedRoundTick.swift
//  ThemedControls
//
//  A round tick: a filled accent circle with a check when on, a ring when off.
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A round tick for a list of things to choose (a card's "send this"): when on, a circle filled with the palette's
/// accent and a check in the colour that reads on it (`onAccent`); when off, a ring in the foreground's colour; when
/// disabled, a fainter dashed ring that cannot be ticked. Only drawing is overridden: toggling, target/action and
/// click tracking are a `.switch` button's. The circle is ``diameter`` across, centred in whatever frame the host
/// gives it, so a larger frame is a larger place to click.
open class ThemedRoundTick: NSButton {
    /// The circle's width and height.
    public static let diameter: CGFloat = 16

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setButtonType(.switch)
        isBordered = false
        title = ""
        imagePosition = .imageOnly
        NotificationCenter.default.addObserver(self, selector: #selector(themeChanged), name: ThemedControls.paletteDidChange, object: nil)
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }
    deinit { NotificationCenter.default.removeObserver(self) }

    @objc private func themeChanged() { needsDisplay = true }

    /// Keep the accent crisp inside vibrant rows.
    open override var allowsVibrancy: Bool { false }

    open override var intrinsicContentSize: NSSize { NSSize(width: Self.diameter, height: Self.diameter) }

    /// The circle, centred in the bounds.
    public var circleRect: NSRect {
        let d = Self.diameter
        return NSRect(x: (bounds.width - d) / 2, y: (bounds.height - d) / 2, width: d, height: d)
    }

    /// A point of the check, as fractions of the circle measured from its visual bottom left.
    public func checkPoint(_ fx: CGFloat, _ fyFromBottom: CGFloat) -> NSPoint {
        let c = circleRect
        return NSPoint(x: c.minX + c.width * fx, y: isFlipped ? c.maxY - c.height * fyFromBottom : c.minY + c.height * fyFromBottom)
    }

    /// The colour the check is drawn in: what reads on the accent.
    public var checkColor: NSColor { ThemedControls.palette.onAccent }

    open override func draw(_ dirtyRect: NSRect) {
        let palette = ThemedControls.palette
        if state == .on && isEnabled {
            palette.accent.setFill()
            NSBezierPath(ovalIn: circleRect).fill()
            let check = NSBezierPath()
            check.lineWidth = 1.8
            check.lineCapStyle = .round
            check.lineJoinStyle = .round
            check.move(to: checkPoint(0.28, 0.50))
            check.line(to: checkPoint(0.44, 0.34))
            check.line(to: checkPoint(0.73, 0.66))
            checkColor.setStroke()
            check.stroke()
        } else {
            let ring = NSBezierPath(ovalIn: circleRect.insetBy(dx: 0.75, dy: 0.75))
            ring.lineWidth = 1.5
            if !isEnabled { ring.setLineDash([2, 2], count: 2, phase: 0) }
            palette.foreground.withAlphaComponent(isEnabled ? 0.45 : 0.25).setStroke()
            ring.stroke()
        }
    }
}
