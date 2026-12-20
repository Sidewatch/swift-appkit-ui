//
//  ThemedTextArea.swift
//  ThemedControls
//
//  A box for a message of several lines: it starts a few lines tall, grows with its text up to a limit
//  and scrolls past it, with a placeholder while empty.
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import AppKitViews

/// A themed box for a message of several lines, in the input field's colours: at least `minimumLines` tall,
/// growing a line per line typed up to `maximumLines`, then scrolling. With `onReturn` set, Return calls it (a host
/// sends what is written) and ⇧Return and ⌥Return start a new line; without it Return starts one too, for a host that
/// takes ⌘Return (`onCommandReturn`). Tab moves to the next control. The placeholder shows while it is empty.
/// It reports the height it wants through its intrinsic size, so a host lays it out with Auto Layout.
public final class ThemedTextArea: NSView, NSTextViewDelegate {
    /// Return was pressed (without Shift or Option). Nil: Return starts a new line.
    public var onReturn: (() -> Void)?
    /// ⌘Return was pressed while the keyboard is in the box. Nil: the key goes on to the menus.
    public var onCommandReturn: (() -> Void)?
    /// ⌥Return was pressed. False, or nil: it starts a new line, as ⇧Return does.
    public var onOptionReturn: (() -> Bool)?
    /// ↓ was pressed with the caret on the last line: a host moves the keyboard to what is under the box. Nil: the
    /// caret goes to the end of the text, as in any text view.
    public var onMoveDownPastEnd: (() -> Void)?
    /// The person changed the text (a host setting ``string`` is not told).
    public var onChange: (() -> Void)?
    /// Whether the text can be edited; off, what is written shows muted.
    public var isEnabled = true {
        didSet {
            guard isEnabled != oldValue else { return }
            textView.isEditable = isEnabled
            reTheme()
        }
    }
    /// The lines it is at least, and at most before it scrolls.
    public var minimumLines = 3 { didSet { invalidateIntrinsicContentSize() } }
    public var maximumLines = 8 { didSet { invalidateIntrinsicContentSize() } }
    /// The hint shown while it is empty.
    public var placeholderString: String {
        get { placeholder.stringValue }
        set {
            placeholder.stringValue = newValue
            textView.setAccessibilityLabel(newValue)  // the label over the text is not tied to it for VoiceOver
        }
    }
    /// What is written.
    public var string: String {
        get { textView.string }
        set {
            textView.string = newValue
            undo.removeAllActions()  // they describe the text just replaced
            textChanged()
        }
    }

    /// A view kept inside the box at its bottom right (a send button, a picker beside it), the text kept clear of it:
    /// the text wraps short of its width. Nil for none.
    public var accessoryView: NSView? {
        didSet {
            oldValue?.removeFromSuperview()
            accessoryConstraints.forEach { $0.isActive = false }
            accessoryConstraints = []
            guard let view = accessoryView else { scrollTrailing?.constant = -1; return }
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            accessoryConstraints = [
                view.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.accessoryMargin),
                view.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Self.accessoryMargin),
            ]
            NSLayoutConstraint.activate(accessoryConstraints)
            accessoryDidResize()
        }
    }

    /// The accessory changed its width (a picker's title): the text makes room for it again.
    public func accessoryDidResize() {
        guard let view = accessoryView else { return }
        scrollTrailing?.constant = -(view.fittingSize.width + Self.accessoryMargin * 2)
    }
    /// The space between the accessory and the box's edges.
    public static let accessoryMargin: CGFloat = 6
    private var accessoryConstraints: [NSLayoutConstraint] = []
    private var scrollTrailing: NSLayoutConstraint?

    private let scroll = NSScrollView()
    private let textView = NSTextView()
    /// The box's own, so a host that empties it after a send can drop the undo steps of the text that went.
    private let undo = UndoManager()
    private let placeholder = NSTextField(labelWithString: "")
    private static let inset = NSSize(width: 8, height: 6)

    public convenience init() { self.init(frame: .zero) }
    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        build()
    }
    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }
    deinit { NotificationCenter.default.removeObserver(self) }

    private func build() {
        wantsLayer = true
        layer?.cornerRadius = 6
        layer?.borderWidth = 1
        textView.frame = NSRect(x: 0, y: 0, width: 200, height: 40)
        textView.configureForVerticalScrolling()
        textView.font = .systemFont(ofSize: NSFont.systemFontSize)
        textView.isRichText = false
        textView.drawsBackground = false
        textView.allowsUndo = true
        textView.textContainerInset = Self.inset
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.delegate = self
        scroll.documentView = textView
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.translatesAutoresizingMaskIntoConstraints = false
        addSubview(scroll)
        placeholder.font = textView.font
        placeholder.lineBreakMode = .byTruncatingTail
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        addSubview(placeholder)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: topAnchor, constant: 1),
            scroll.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1),
            scroll.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 1),
            placeholder.topAnchor.constraint(equalTo: topAnchor, constant: 1 + Self.inset.height),
            placeholder.leadingAnchor.constraint(
                equalTo: leadingAnchor, constant: 1 + Self.inset.width + (textView.textContainer?.lineFragmentPadding ?? 5)),
            placeholder.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -Self.inset.width),
        ])
        scrollTrailing = scroll.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -1)
        scrollTrailing?.isActive = true
        NotificationCenter.default.addObserver(self, selector: #selector(reTheme), name: ThemedControls.paletteDidChange, object: nil)
        reTheme()
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        textView.disableSystemTextIntelligence()
    }

    /// Where the text is laid out, in the box's coordinates, for a host's tests.
    public var textFrameForTesting: NSRect { scroll.frame }

    /// Puts the keyboard in the box.
    public func focus() { window?.makeFirstResponder(textView) }

    /// Whether nothing is laid out under the caret's line, a wrapped line counting as one.
    private var caretIsOnLastLine: Bool {
        let caret = NSMaxRange(textView.selectedRange())
        guard caret < (textView.string as NSString).length else { return true }
        guard let lm = textView.layoutManager, let tc = textView.textContainer else { return false }
        lm.ensureLayout(for: tc)
        let line = lm.lineFragmentRect(forGlyphAt: lm.glyphIndexForCharacter(at: caret), effectiveRange: nil)
        return lm.extraLineFragmentRect.isEmpty && line.maxY >= lm.usedRect(for: tc).maxY - 0.5
    }

    /// The height of one line of its text.
    private var lineHeight: CGFloat {
        let font = textView.font ?? .systemFont(ofSize: NSFont.systemFontSize)
        return ceil(font.ascender - font.descender + font.leading)
    }

    /// Its text's height laid out at its present width, between the minimum and maximum lines, with its padding.
    public override var intrinsicContentSize: NSSize {
        var used: CGFloat = 0
        if let lm = textView.layoutManager, let tc = textView.textContainer {
            lm.ensureLayout(for: tc)
            used = lm.usedRect(for: tc).height
        }
        let lines = min(max(used, lineHeight * CGFloat(minimumLines)), lineHeight * CGFloat(maximumLines))
        return NSSize(width: NSView.noIntrinsicMetric, height: ceil(lines + Self.inset.height * 2 + 2))
    }

    public override func layout() {
        super.layout()
        invalidateIntrinsicContentSize()  // a new width wraps the text again
    }

    private func textChanged() {
        placeholder.isHidden = !textView.string.isEmpty
        invalidateIntrinsicContentSize()
    }

    public func textDidChange(_ notification: Notification) {
        textChanged()
        onChange?()
    }

    public func undoManager(for view: NSTextView) -> UndoManager? { undo }

    /// ⌘Return, only while the keyboard is in the box: the key is offered to every view of the window.
    public override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard let onCommandReturn, isEnabled, flags == .command, event.keyCode == 36 || event.keyCode == 76,
            window?.firstResponder === textView
        else { return super.performKeyEquivalent(with: event) }
        onCommandReturn()
        return true
    }

    public func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        switch selector {
        case #selector(NSResponder.insertTab(_:)):
            window?.selectKeyView(following: textView)
            return true
        case #selector(NSResponder.insertBacktab(_:)):
            window?.selectKeyView(preceding: textView)
            return true
        case #selector(NSResponder.insertNewline(_:)):
            guard onReturn != nil else { return false }
            if NSApp.currentEvent?.modifierFlags.contains(.shift) == true {
                textView.insertText("\n", replacementRange: textView.selectedRange())
                return true
            }
            onReturn?()
            return true
        case #selector(NSResponder.moveDown(_:)):
            guard let onMoveDownPastEnd, caretIsOnLastLine else { return false }
            onMoveDownPastEnd()
            return true
        case #selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)):
            if onOptionReturn?() == true { return true }
            textView.insertText("\n", replacementRange: textView.selectedRange())
            return true
        default:
            return false
        }
    }

    @objc private func reTheme() {
        let palette = ThemedControls.palette
        layer?.backgroundColor = palette.elevatedSurface(dark: 0.07, light: 0.04).cgColor
        layer?.borderColor = palette.rowSeparator.cgColor
        textView.textColor = isEnabled ? palette.foreground : palette.mutedText
        textView.insertionPointColor = palette.accent
        placeholder.textColor = palette.mutedText
        appearance = NSAppearance(named: palette.isDark ? .darkAqua : .aqua)
    }

    /// The text view, for tests and harnesses to type into.
    public var textViewForTesting: NSTextView { textView }
}
