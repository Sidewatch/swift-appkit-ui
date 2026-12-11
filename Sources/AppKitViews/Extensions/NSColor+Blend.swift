//
//  NSColor+Blend.swift
//  AppKitViews
//
//  Blending one colour toward another.
//
//  Created by David Sherlock on 9/27/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

public extension NSColor {
    /// This colour, in sRGB, blended `fraction` of the way toward `other` — how a surface is
    /// lifted off a background. Falls back to `self` when the blend cannot be computed.
    func blended(_ fraction: CGFloat, toward other: NSColor) -> NSColor {
        let a = usingColorSpace(.sRGB) ?? self
        let b = other.usingColorSpace(.sRGB) ?? other
        return a.blended(withFraction: fraction, of: b) ?? self
    }

    /// This colour laid over `page` as a layer over a layer: its own alpha decides how much of the page shows,
    /// and the answer is opaque where the page is. Worked in sRGB components, so an opaque colour comes back
    /// exactly itself (AppKit's own blend answers in another colour space, a visible step off on a saturated
    /// colour). Falls back to `self` when either colour has no sRGB form.
    func composited(over page: NSColor) -> NSColor {
        guard let ink = usingColorSpace(.sRGB), let base = page.usingColorSpace(.sRGB) else { return self }
        let alpha = ink.alphaComponent
        func mix(_ over: CGFloat, _ under: CGFloat) -> CGFloat { under + (over - under) * alpha }
        return NSColor(
            srgbRed: mix(ink.redComponent, base.redComponent), green: mix(ink.greenComponent, base.greenComponent),
            blue: mix(ink.blueComponent, base.blueComponent), alpha: alpha + base.alphaComponent * (1 - alpha))
    }
}
