//
//  ThemedSendButton.swift
//  ThemedControls
//
//  A round send button: an up arrow in a circle of the palette's main button colour.
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A round send button, as a chat box has at its bottom right: an up arrow in a circle of the palette's main button
/// colour (`buttonBackground`, the arrow in `buttonForeground`), faded while disabled. It is a surface's one main
/// action. Only drawing is overridden: target/action and click tracking are a momentary push button's.
open class ThemedSendButton: NSButton {
    /// The circle's width and height.
    public static let diameter: CGFloat = 24

    /// How opaque it is while disabled.
    public static let disabledAlpha: CGFloat = 0.35

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setButtonType(.momentaryPushIn)
        isBordered = false
        title = ""
        imagePosition = .imageOnly
        NotificationCenter.default.addObserver(self, selector: #selector(themeChanged), name: ThemedControls.paletteDidChange, object: nil)
    }

    /// A send button read aloud and shown as a tooltip as `label`.
    public convenience init(label: String, target: AnyObject? = nil, action: Selector? = nil) {
        self.init(frame: NSRect(x: 0, y: 0, width: Self.diameter, height: Self.diameter))
        toolTip = label
        setAccessibilityLabel(label)
        self.target = target
        self.action = action
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }
    deinit { NotificationCenter.default.removeObserver(self) }

    @objc private func themeChanged() { needsDisplay = true }

    open override var isEnabled: Bool { didSet { needsDisplay = true } }
    open override var allowsVibrancy: Bool { false }
    open override var intrinsicContentSize: NSSize { NSSize(width: Self.diameter, height: Self.diameter) }

    /// The circle, centred in the bounds.
    public var circleRect: NSRect {
        let d = Self.diameter
        return NSRect(x: (bounds.width - d) / 2, y: (bounds.height - d) / 2, width: d, height: d)
    }

    open override func draw(_ dirtyRect: NSRect) {
        let palette = ThemedControls.palette
        let alpha = isEnabled ? (isHighlighted ? 0.8 : 1) : Self.disabledAlpha
        palette.buttonBackground.withAlphaComponent(alpha).setFill()
        NSBezierPath(ovalIn: circleRect).fill()
        let config = NSImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        guard let arrow = NSImage(systemSymbolName: "arrow.up", accessibilityDescription: nil)?.withSymbolConfiguration(config)
        else { return }
        let ink = palette.buttonForeground.withAlphaComponent(alpha)
        let tinted = NSImage(size: arrow.size, flipped: false) { rect in
            arrow.draw(in: rect)
            ink.set()
            rect.fill(using: .sourceAtop)
            return true
        }
        let size = tinted.size
        let c = circleRect
        tinted.draw(
            in: NSRect(x: c.midX - size.width / 2, y: c.midY - size.height / 2, width: size.width, height: size.height),
            from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
    }
}
