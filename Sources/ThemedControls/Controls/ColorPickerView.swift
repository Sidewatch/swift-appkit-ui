//
//  ColorPickerView.swift
//  ThemedControls
//
//  An editor's colour picker for one CSS literal: a saturation square, hue and alpha strips,
//  the colour's text in its own notation, and the original to go back to.
//
//  Created by David Sherlock on 12/9/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import AppKitViews
import TextOps

/// The picker an editor shows for a colour literal, laid out after VS Code's: a header with the
/// new colour and its text (click it to write the colour in the next notation: hex, `rgb()`,
/// `hsl()`, `hwb()`) beside the original (click it to go back); a saturation/brightness square;
/// a hue strip and an alpha strip; and a field that takes any CSS colour typed into it.
///
/// It holds the colour as HSV (``HSVColor``) so a grey keeps its hue while the square is dragged
/// through it, and writes text with ``CSSColorFormatter`` in the literal's notation, so
/// `rgba(0, 0, 0, .5)` stays an `rgba` with commas. ``onChange`` gets the new text whenever the
/// text changes, never for a drag that lands on the same text. The host owns the document edit.
public final class ColorPickerView: NSView, NSTextFieldDelegate {

    /// The size the picker lays itself out for.
    public static let preferredSize = NSSize(width: 248, height: 232)

    /// The text the literal should now read, after every change that alters it.
    public var onChange: ((String) -> Void)?

    /// The colour and notation the picker opened with.
    public let originalColor: CSSColor
    public let originalNotation: CSSColorNotation

    /// The colour as the picker holds it.
    public private(set) var hsv: HSVColor
    /// The notation the text is written in.
    public private(set) var notation: CSSColorNotation
    /// The current text: ``color`` in ``notation``.
    public private(set) var text: String

    /// The current colour.
    public var color: CSSColor { hsv.color }

    /// Whether the text differs from the text the picker opened with.
    public var hasChanged: Bool { text != originalText }

    private let originalText: String
    private let field = NSTextField()
    private enum Region { case square, hue, alpha }
    private var dragging: Region?

    public init(color: CSSColor, notation: CSSColorNotation) {
        originalColor = color
        originalNotation = notation
        hsv = HSVColor(color)
        self.notation = notation
        originalText = CSSColorFormatter.format(color, as: notation)
        text = originalText
        super.init(frame: NSRect(origin: .zero, size: Self.preferredSize))
        setUpField()
        setAccessibilityRole(.group)
        setAccessibilityLabel(String(localized: "Color Picker", bundle: .module))
        NotificationCenter.default.addObserver(
            self, selector: #selector(paletteChanged), name: ThemedControls.paletteDidChange, object: nil)
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }
    deinit { NotificationCenter.default.removeObserver(self) }

    public nonisolated override var isFlipped: Bool { true }

    // MARK: - Changing the colour (what the pointer and the field call)

    /// Moves the square's marker: saturation left to right, value (brightness) bottom to top.
    public func setSaturation(_ s: Double, value v: Double) {
        update(HSVColor(hue: hsv.hue, saturation: s, value: v, alpha: hsv.alpha))
    }

    /// Moves the hue strip's marker, in degrees.
    public func setHue(_ h: Double) {
        update(HSVColor(hue: min(max(h, 0), 359.999), saturation: hsv.saturation, value: hsv.value, alpha: hsv.alpha))
    }

    /// Moves the alpha strip's marker, 0...1.
    public func setAlpha(_ a: Double) {
        update(HSVColor(hue: hsv.hue, saturation: hsv.saturation, value: hsv.value, alpha: a))
    }

    /// Writes the colour in the next notation (hex → rgb → hsl → hwb → hex).
    public func cycleNotation() {
        notation = notation.next
        refreshText()
    }

    /// Goes back to the colour and notation the picker opened with.
    public func resetToOriginal() {
        notation = originalNotation
        update(HSVColor(originalColor))
    }

    /// Takes a typed CSS colour, in its own notation; false (and nothing changes) when it is not one.
    @discardableResult public func apply(typed: String) -> Bool {
        guard let (c, n) = CSSColorParser.parse(typed) else { return false }
        notation = n
        update(HSVColor(c, keepingHue: hsv.hue))
        return true
    }

    private func update(_ new: HSVColor) {
        hsv = new
        refreshText()
    }

    private func refreshText() {
        let new = CSSColorFormatter.format(hsv.color, as: notation)
        field.stringValue = new
        needsDisplay = true
        guard new != text else { return }
        text = new
        onChange?(new)
    }

    // MARK: - Layout

    private let pad: CGFloat = 8
    private let strip: CGFloat = 16
    private let headerHeight: CGFloat = 26
    private let fieldHeight: CGFloat = 24

    var headerRect: NSRect { NSRect(x: pad, y: pad, width: bounds.width - 2 * pad, height: headerHeight) }
    var originalRect: NSRect { NSRect(x: headerRect.maxX - 56, y: headerRect.minY, width: 56, height: headerHeight) }
    var currentRect: NSRect { NSRect(x: headerRect.minX, y: headerRect.minY, width: headerRect.width - 56, height: headerHeight) }
    private var bodyTop: CGFloat { headerRect.maxY + pad }
    private var bodyHeight: CGFloat { bounds.height - bodyTop - pad - fieldHeight - pad }
    var squareRect: NSRect { NSRect(x: pad, y: bodyTop, width: bounds.width - 2 * pad - 2 * (strip + pad), height: bodyHeight) }
    var hueRect: NSRect { NSRect(x: squareRect.maxX + pad, y: bodyTop, width: strip, height: bodyHeight) }
    var alphaRect: NSRect { NSRect(x: hueRect.maxX + pad, y: bodyTop, width: strip, height: bodyHeight) }

    private func setUpField() {
        field.stringValue = text
        field.font = .mono(12)
        field.isBordered = true
        field.bezelStyle = .roundedBezel
        field.focusRingType = .none
        field.delegate = self
        field.target = self
        field.action = #selector(fieldCommitted)
        field.setAccessibilityLabel(String(localized: "Color Value", bundle: .module))
        addSubview(field)
    }

    public override func layout() {
        super.layout()
        field.frame = NSRect(x: pad, y: bounds.height - pad - fieldHeight, width: bounds.width - 2 * pad, height: fieldHeight)
    }

    @objc private func fieldCommitted() {
        if !apply(typed: field.stringValue) { field.stringValue = text }
    }

    @objc private func paletteChanged() { needsDisplay = true }

    // MARK: - Pointer

    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    public override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if currentRect.contains(p) { return cycleNotation() }
        if originalRect.contains(p) { return resetToOriginal() }
        press(at: p)
    }

    public override func mouseDragged(with event: NSEvent) { drag(to: convert(event.locationInWindow, from: nil)) }
    public override func mouseUp(with event: NSEvent) { dragging = nil }

    /// Applies a pointer position to the region the drag began in, clamped to it.
    func drag(to p: NSPoint) {
        switch dragging {
        case .square:
            let r = squareRect
            setSaturation(Double((p.x - r.minX) / r.width), value: Double(1 - (p.y - r.minY) / r.height))
        case .hue:
            setHue(Double((p.y - hueRect.minY) / hueRect.height) * 360)
        case .alpha:
            setAlpha(Double(1 - (p.y - alphaRect.minY) / alphaRect.height))
        case nil:
            break
        }
    }

    /// Begins a drag in the region under `p` and applies it. A region takes a few points past its
    /// edges (`NSRect.contains` leaves out the far edges, and a strip is thin): a press there
    /// lands on the nearest value rather than nowhere.
    func press(at p: NSPoint) {
        func hit(_ r: NSRect) -> Bool { r.insetBy(dx: -3, dy: -3).contains(p) }
        dragging = hit(squareRect) ? .square : hit(hueRect) ? .hue : hit(alphaRect) ? .alpha : nil
        drag(to: p)
    }

    // MARK: - Drawing

    public override func draw(_ dirtyRect: NSRect) {
        let palette = ThemedControls.palette
        palette.sidebarBackground.setFill()
        bounds.fill()
        drawHeader(palette)
        drawSquare()
        drawHue()
        drawAlpha()
    }

    private func drawHeader(_ palette: any ControlPalette) {
        let clip = NSBezierPath(roundedRect: headerRect, xRadius: 4, yRadius: 4)
        NSGraphicsContext.saveGraphicsState()
        clip.addClip()
        drawCheckerboard(in: headerRect)
        color.nsColor.setFill()
        currentRect.fill()
        originalColor.nsColor.setFill()
        originalRect.fill()
        NSGraphicsContext.restoreGraphicsState()
        palette.border.setStroke()
        clip.lineWidth = 1
        clip.stroke()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.mono(12, weight: .medium), .foregroundColor: readableText(on: color, over: palette),
        ]
        let s = text as NSString
        let size = s.size(withAttributes: attrs)
        s.draw(
            at: NSPoint(x: currentRect.midX - size.width / 2, y: currentRect.midY - size.height / 2), withAttributes: attrs)
    }

    /// Black or white, whichever reads on `c` composited over the picker's own background.
    private func readableText(on c: CSSColor, over palette: any ControlPalette) -> NSColor {
        let bg = palette.sidebarBackground.usingColorSpace(.sRGB) ?? .black
        func blend(_ fg: Double, _ back: CGFloat) -> Double { fg * c.alpha + Double(back) * (1 - c.alpha) }
        let r = blend(c.red, bg.redComponent), g = blend(c.green, bg.greenComponent), b = blend(c.blue, bg.blueComponent)
        return (0.299 * r + 0.587 * g + 0.114 * b) > 0.55 ? .black : .white
    }

    private func drawSquare() {
        let r = squareRect
        let path = NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3)
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        HSVColor(hue: hsv.hue, saturation: 1, value: 1).color.nsColor.setFill()
        r.fill()
        NSGradient(starting: .white, ending: NSColor.white.withAlphaComponent(0))?.draw(in: r, angle: 0)
        // Flipped view: 90° runs top to bottom.
        NSGradient(starting: NSColor.black.withAlphaComponent(0), ending: .black)?.draw(in: r, angle: 90)
        NSGraphicsContext.restoreGraphicsState()
        let marker = NSPoint(x: r.minX + CGFloat(hsv.saturation) * r.width, y: r.minY + CGFloat(1 - hsv.value) * r.height)
        drawRing(at: marker)
    }

    private func drawHue() {
        let r = hueRect
        let stops = stride(from: 0.0, through: 360.0, by: 60.0).map {
            HSVColor(hue: $0 == 360 ? 359.999 : $0, saturation: 1, value: 1).color.nsColor
        }
        let path = NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3)
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        NSGradient(colors: stops)?.draw(in: r, angle: 90)
        NSGraphicsContext.restoreGraphicsState()
        drawBar(in: r, at: r.minY + CGFloat(hsv.hue / 360) * r.height)
    }

    private func drawAlpha() {
        let r = alphaRect
        let path = NSBezierPath(roundedRect: r, xRadius: 3, yRadius: 3)
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        drawCheckerboard(in: r)
        let opaque = CSSColor(red: color.red, green: color.green, blue: color.blue).nsColor
        NSGradient(starting: opaque, ending: opaque.withAlphaComponent(0))?.draw(in: r, angle: 90)
        NSGraphicsContext.restoreGraphicsState()
        drawBar(in: r, at: r.minY + CGFloat(1 - hsv.alpha) * r.height)
    }

    private func drawCheckerboard(in r: NSRect) {
        NSColor.white.setFill()
        r.fill()
        NSColor(white: 0.8, alpha: 1).setFill()
        let cell: CGFloat = 4
        var y = r.minY
        var row = 0
        while y < r.maxY {
            var x = r.minX + (row % 2 == 0 ? 0 : cell)
            while x < r.maxX {
                NSRect(x: x, y: y, width: cell, height: cell).intersection(r).fill()
                x += 2 * cell
            }
            y += cell
            row += 1
        }
    }

    private func drawRing(at p: NSPoint) {
        let ring = NSBezierPath(ovalIn: NSRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10))
        ring.lineWidth = 2
        NSColor.white.setStroke()
        ring.stroke()
        let outer = NSBezierPath(ovalIn: NSRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12))
        outer.lineWidth = 0.5
        NSColor.black.withAlphaComponent(0.5).setStroke()
        outer.stroke()
    }

    private func drawBar(in r: NSRect, at y: CGFloat) {
        let bar = NSRect(x: r.minX - 2, y: min(max(y, r.minY), r.maxY) - 2, width: r.width + 4, height: 4)
        let path = NSBezierPath(roundedRect: bar, xRadius: 1.5, yRadius: 1.5)
        NSColor.white.setFill()
        path.fill()
        NSColor.black.withAlphaComponent(0.5).setStroke()
        path.lineWidth = 0.5
        path.stroke()
    }
}
