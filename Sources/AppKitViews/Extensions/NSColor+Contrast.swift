//
//  NSColor+Contrast.swift
//  AppKitViews
//
//  How far apart two colours read: WCAG relative luminance and contrast ratio.
//
//  Created by David Sherlock on 10/13/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

public extension NSColor {
    /// WCAG 2 relative luminance, 0 (black) to 1 (white), of this colour in sRGB. Alpha is
    /// ignored. Nil when the colour has no sRGB form (a pattern colour).
    var relativeLuminance: CGFloat? {
        guard let c = usingColorSpace(.sRGB) else { return nil }
        func linear(_ v: CGFloat) -> CGFloat { v <= 0.040_45 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
    }

    /// WCAG 2 contrast ratio against `other`: 1 (the same luminance) to 21 (black on white).
    /// 1 when either colour has no sRGB form.
    func contrastRatio(with other: NSColor) -> CGFloat {
        guard let a = relativeLuminance, let b = other.relativeLuminance else { return 1 }
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Text that reads ON this colour as a fill: a soft black on a light colour (luminance over 0.6,
    /// sRGB-weighted), white on anything darker or anything that cannot be read in sRGB.
    var textOnTop: NSColor {
        guard let c = usingColorSpace(.sRGB) else { return .white }
        let luminance = 0.2126 * c.redComponent + 0.7152 * c.greenComponent + 0.0722 * c.blueComponent
        return luminance > 0.6 ? NSColor.black.withAlphaComponent(0.85) : .white
    }

    /// The least a switch's white knob may read against its track, as a WCAG contrast ratio.
    static let knobContrastFloor: CGFloat = 2

    /// A switch's knob ON this colour as its track: white, as a switch's knob is, unless white reads under
    /// `knobContrastFloor` there (a lime, a mint, a pale pink), where it is a soft black. Not `textOnTop`: a
    /// knob is a shape with a shadow and reads at far less contrast than text, so on a mid blue the text goes
    /// dark and the knob stays white. White too for anything that cannot be read in sRGB.
    var knobOnTop: NSColor {
        guard relativeLuminance != nil, contrastRatio(with: .white) < Self.knobContrastFloor else { return .white }
        return NSColor.black.withAlphaComponent(0.85)
    }
}
