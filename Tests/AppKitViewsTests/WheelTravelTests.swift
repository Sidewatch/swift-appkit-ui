//
//  WheelTravelTests.swift
//  AppKitViewsTests
//
//  A notched wheel's lines become points; a trackpad's points stay as they are.
//
//  Created by David Sherlock on 12/28/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import AppKit
@testable import AppKitViews

/// `NSEvent.wheelTravel(perLine:)`, on events made as the window server makes them.
@MainActor final class WheelTravelTests: XCTestCase {
    /// A wheel event of `lines` (a fraction is what macOS sends for a slow notch), or of points.
    private func wheel(lines: Double = 0, sideways: Double = 0) -> NSEvent {
        let cg = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 2, wheel1: 0, wheel2: 0, wheel3: 0)!
        cg.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: lines)
        cg.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis2, value: sideways)
        return NSEvent(cgEvent: cg)!
    }

    private func trackpad(points: Int32) -> NSEvent {
        NSEvent(cgEvent: CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: points, wheel2: 0, wheel3: 0)!)!
    }

    func testASlowNotchMovesAWholeLine() {
        let slow = wheel(lines: 0.1)
        XCTAssertFalse(slow.hasPreciseScrollingDeltas)
        XCTAssertEqual(slow.scrollingDeltaY, 0.1, accuracy: 0.01, "the event is the slow notch this is about")
        XCTAssertEqual(slow.wheelTravel(perLine: 40).dy, 40)
        XCTAssertEqual(wheel(lines: -0.1).wheelTravel(perLine: 40).dy, -40, "and the same way back")
    }

    func testAFastSpinTravelsAsFarAsItsLines() {
        XCTAssertEqual(wheel(lines: 6).wheelTravel(perLine: 40).dy, 240, accuracy: 0.01)
        XCTAssertEqual(wheel(lines: -6).wheelTravel(perLine: 40).dy, -240, accuracy: 0.01)
    }

    func testTheAxesAreReadApart() {
        let sideways = wheel(sideways: 2).wheelTravel(perLine: 40)
        XCTAssertEqual(sideways.dx, 80, accuracy: 0.01)
        XCTAssertEqual(sideways.dy, 0, "an axis that did not turn does not get a whole line")
    }

    func testATrackpadsPointsAreLeftAlone() {
        let event = trackpad(points: 7)
        XCTAssertTrue(event.hasPreciseScrollingDeltas)
        XCTAssertEqual(event.wheelTravel(perLine: 40).dy, 7)
    }
}
