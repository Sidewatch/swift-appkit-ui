//
//  NSEvent+WheelTravel.swift
//  AppKitViews
//
//  How far a scroll event moves a strip, in points, for a trackpad and a notched wheel alike.
//
//  Created by David Sherlock on 12/28/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit

public extension NSEvent {
    /// How far one line of a notched wheel moves a strip: Chromium's step on the Mac, and so VS Code's.
    static let wheelLineTravel: CGFloat = 40

    /// This scroll event's travel in points. A trackpad or Magic Mouse reports points, taken as they are.
    /// A notched wheel reports LINES (`hasPreciseScrollingDeltas` is false), which macOS speeds up with the
    /// spin: a slow notch is a tenth of a line, a fast one ten or more. Read as points, that crawls. Each
    /// line is `perLine` points, and a notch moves at least one line, so a slow one is still seen to move.
    func wheelTravel(perLine: CGFloat = NSEvent.wheelLineTravel) -> CGVector {
        func travel(_ delta: CGFloat) -> CGFloat {
            guard !hasPreciseScrollingDeltas, delta != 0 else { return delta }
            return (delta < 0 ? min(delta, -1) : max(delta, 1)) * perLine
        }
        return CGVector(dx: travel(scrollingDeltaX), dy: travel(scrollingDeltaY))
    }
}
