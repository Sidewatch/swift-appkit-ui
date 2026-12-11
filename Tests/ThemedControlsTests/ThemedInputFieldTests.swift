//
//  ThemedInputFieldTests.swift
//  ThemedControlsTests
//
//  A themed field starts empty: AppKit's plain cell init starts a cell holding the word "Field".
//
//  Created by David Sherlock on 12/12/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import ThemedControls

@MainActor
final class ThemedInputFieldTests: XCTestCase {
    /// A field made and shown with no text holds none, so its placeholder shows and nothing is sent by mistake.
    func testAFieldAndAStepperFieldStartEmpty() {
        let field = ThemedInputField()
        XCTAssertEqual(field.stringValue, "")
        field.placeholderString = "Message"
        XCTAssertEqual(field.stringValue, "", "a placeholder is not text")
        let stepper = ThemedStepperField()
        XCTAssertNotEqual(stepper.fieldForTesting.stringValue, "Field")
    }
}
