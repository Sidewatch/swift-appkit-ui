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

/// A text button drawn from the palette, where a stock `NSButton`'s system bezel ignores it: by default an
/// opaque secondary button (the palette's `secondaryButtonBackground`, a hairline edge), or, for the one main
/// action of a surface (Send, Commit, Run), solid in the palette's button colours. Re-tints on `ThemedControls.paletteDidChange`; open so a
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

    open override var intrinsicContentSize: NSSize {
        let s = super.intrinsicContentSize
        return NSSize(width: max(62, s.width + 18), height: 22)
    }

    /// The title's colour as drawn now.
    var titleColor: NSColor {
        let palette = ThemedControls.palette
        return (prominent ? palette.buttonForeground : palette.secondaryButtonForeground).withAlphaComponent(enabledAlpha)
    }

    /// The fill as drawn now, opaque while enabled; `pressed` deepens it, the way the system bezel darkens.
    func fillColor(pressed: Bool) -> NSColor {
        let palette = ThemedControls.palette
        let fill = prominent ? palette.buttonBackground : palette.secondaryButtonBackground
        let deepened = pressed ? fill.blended(withFraction: 0.15, of: palette.isDark ? .white : .black) ?? fill : fill
        return deepened.withAlphaComponent(enabledAlpha)
    }

    /// The secondary button's hairline: the text colour, faint, so the button holds its shape on any surface.
    private var edgeColor: NSColor {
        let palette = ThemedControls.palette
        return palette.foreground.withAlphaComponent((palette.isDark ? 0.12 : 0.16) * enabledAlpha)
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
        // The main button needs no edge; a secondary one keeps a hairline so it holds its shape on a card.
        layer?.borderWidth = prominent ? 0 : 1
        layer?.borderColor = edgeColor.cgColor
    }

    /// Pressed: a deeper fill.
    open override func highlight(_ flag: Bool) {
        super.highlight(flag)
        layer?.backgroundColor = fillColor(pressed: flag).cgColor
    }
}
