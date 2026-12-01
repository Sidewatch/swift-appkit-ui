//
//  ThemedPillButton.swift
//  ThemedControls
//
//  The app's text button — the composer's "Send ⏎" pill made shared.
//
//  Created by David Sherlock on 9/3/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

/// A text button drawn from the palette, where a stock `NSButton`'s system bezel ignores it: a quiet,
/// foreground-tinted pill by default, or, for the one main action of a surface (Send, Commit, Run),
/// solid in the palette's button colours. Re-tints on `ThemedControls.paletteDidChange`; open so a
/// subclass can add a closure action.
open class ThemedPillButton: NSButton {
    /// The main action of its surface: drawn solid in `buttonBackground` with `buttonForeground` text.
    /// One per surface; every other button stays quiet.
    open var prominent = false { didSet { applyTheme() } }

    /// Creates a pill titled `title` that sends `action` to `target`.
    public convenience init(title: String, target: AnyObject? = nil, action: Selector? = nil) {
        self.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
    }
    public override init(frame: NSRect) { super.init(frame: frame); setup() }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }
    deinit { NotificationCenter.default.removeObserver(self) }

    private func setup() {
        isBordered = false
        wantsLayer = true
        layer?.cornerRadius = 5
        layer?.borderWidth = 1
        setButtonType(.momentaryPushIn)
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 22).isActive = true
        widthAnchor.constraint(greaterThanOrEqualToConstant: 62).isActive = true
        NotificationCenter.default.addObserver(
            self, selector: #selector(applyTheme),
            name: ThemedControls.paletteDidChange, object: nil)
        applyTheme()
    }

    open override var title: String { didSet { applyTheme() } }
    /// A disabled pill dims to 40%, as the stock bezel greys out; a bright one reads as clickable.
    open override var isEnabled: Bool { didSet { applyTheme() } }
    private var enabledAlpha: CGFloat { isEnabled ? 1 : 0.4 }
    private var restingFillAlpha: CGFloat { (ThemedControls.palette.isDark ? 0.16 : 0.12) * enabledAlpha }

    open override var intrinsicContentSize: NSSize {
        let s = super.intrinsicContentSize
        return NSSize(width: max(62, s.width + 18), height: 22)
    }

    /// The quiet pill's tint: the palette's text colour.
    private var tint: NSColor { ThemedControls.palette.foreground }

    /// The title's colour as drawn now.
    var titleColor: NSColor {
        (prominent ? ThemedControls.palette.buttonForeground : tint).withAlphaComponent(enabledAlpha)
    }

    /// The fill as drawn now; `pressed` deepens it, the way the system bezel darkens.
    func fillColor(pressed: Bool) -> NSColor {
        let palette = ThemedControls.palette
        guard prominent else { return tint.withAlphaComponent(pressed ? 0.32 : restingFillAlpha) }
        let fill = palette.buttonBackground
        let deepened = pressed ? fill.blended(withFraction: 0.15, of: palette.isDark ? .white : .black) ?? fill : fill
        return deepened.withAlphaComponent(enabledAlpha)
    }

    /// Repaints title, fill and border from the palette; subclasses call super.
    @objc open func applyTheme() {
        let para = NSMutableParagraphStyle(); para.alignment = .center
        attributedTitle = NSAttributedString(
            string: title,
            attributes: [
                .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: titleColor,
                .paragraphStyle: para,
            ])
        layer?.backgroundColor = fillColor(pressed: false).cgColor
        // The solid button needs no edge; the quiet one is outlined so it reads as a button at all.
        layer?.borderWidth = prominent ? 0 : 1
        layer?.borderColor = tint.withAlphaComponent(0.35 * enabledAlpha).cgColor
    }

    /// Pressed: a deeper fill.
    open override func highlight(_ flag: Bool) {
        super.highlight(flag)
        layer?.backgroundColor = fillColor(pressed: flag).cgColor
    }
}
