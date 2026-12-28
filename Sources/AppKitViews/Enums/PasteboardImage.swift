//
//  PasteboardImage.swift
//  AppKitViews
//
//  An image a drop or a paste carries: a file, or bytes with no file behind them.
//
//  Created by David Sherlock on 12/28/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import Foundation

/// An image a drop or a paste carries (``AppKit/NSPasteboard/readImages(extensions:receive:)``).
public enum PasteboardImage: Equatable, Sendable {
    /// An image file: one the person dragged, or a promised one, received into the drops folder.
    case file(URL)
    /// PNG bytes with no file behind them: a screenshot taken to the clipboard, an image copied in a browser.
    case png(Data)
}
