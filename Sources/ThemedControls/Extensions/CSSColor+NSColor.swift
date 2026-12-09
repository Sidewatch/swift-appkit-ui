//
//  CSSColor+NSColor.swift
//  ThemedControls
//
//  A CSS colour as the AppKit colour that draws it.
//
//  Created by David Sherlock on 12/9/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import TextOps

extension CSSColor {
    /// The colour in the sRGB space CSS colours are defined in.
    public var nsColor: NSColor { NSColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
}
