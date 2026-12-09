//
//  QuickLookSessionTests.swift
//  AppKitViewsTests
//
//  The panel's data source follows the files; keys go to the owner; letting go clears it.
//

import AppKit
import Quartz
import XCTest

@testable import AppKitViews

@MainActor
final class QuickLookSessionTests: XCTestCase {

    private let a = URL(fileURLWithPath: "/tmp/a.png"), b = URL(fileURLWithPath: "/tmp/b.wav")

    func testBeginShowsTheFilesAndReloadFollowsThem() throws {
        var files = [a, b]
        let session = QuickLookSession { files }
        let panel = try XCTUnwrap(QLPreviewPanel.shared())
        XCTAssertEqual(session.items, [], "nothing read before the panel asks")
        session.begin(panel)
        XCTAssertTrue(panel.dataSource === session)
        XCTAssertEqual(session.numberOfPreviewItems(in: panel), 2)
        XCTAssertEqual(session.previewPanel(panel, previewItemAt: 1) as? NSURL, b as NSURL)
        XCTAssertNil(session.previewPanel(panel, previewItemAt: 2), "past the end")
        files = [b]
        session.reload()
        XCTAssertEqual(session.items, [b], "a selection change reaches the panel")
        session.end(panel)
        XCTAssertNil(panel.dataSource)
        XCTAssertNil(session.panel)
        files = [a]
        session.reload()
        XCTAssertEqual(session.items, [], "no reload once the panel let go")
    }

    func testTheSameFilesDoNotRestartThePanel() throws {
        let session = QuickLookSession { [self] in [a, b] }
        let panel = try XCTUnwrap(QLPreviewPanel.shared())
        session.begin(panel)
        panel.currentPreviewItemIndex = 1
        session.reload()
        XCTAssertEqual(panel.currentPreviewItemIndex, 1, "an arrow that lands on the same files keeps the panel where it is")
        session.end(panel)
    }

    func testEndLeavesAnotherControllersDataSource() throws {
        let mine = QuickLookSession { [self] in [a] }
        let other = QuickLookSession { [self] in [b] }
        let panel = try XCTUnwrap(QLPreviewPanel.shared())
        mine.begin(panel)
        other.begin(panel)
        mine.end(panel)
        XCTAssertTrue(panel.dataSource === other, "a late end must not clear the next controller")
        other.end(panel)
    }

    func testKeysGoToTheOwnerOnlyOnKeyDown() throws {
        let session = QuickLookSession { [] }
        let panel = try XCTUnwrap(QLPreviewPanel.shared())
        var seen: [UInt16] = []
        session.onKey = {
            seen.append($0.keyCode); return true
        }
        let down = try XCTUnwrap(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 125))
        let up = try XCTUnwrap(
            NSEvent.keyEvent(
                with: .keyUp, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: 125))
        XCTAssertTrue(session.previewPanel(panel, handle: down))
        XCTAssertFalse(session.previewPanel(panel, handle: up))
        XCTAssertEqual(seen, [125])
    }

    func testSourceFrameAsksTheOwner() throws {
        let session = QuickLookSession { [] }
        let panel = try XCTUnwrap(QLPreviewPanel.shared())
        XCTAssertEqual(session.previewPanel(panel, sourceFrameOnScreenFor: a as NSURL), .zero)
        session.sourceFrame = { [a] url in url == a ? NSRect(x: 1, y: 2, width: 3, height: 4) : nil }
        XCTAssertEqual(session.previewPanel(panel, sourceFrameOnScreenFor: a as NSURL), NSRect(x: 1, y: 2, width: 3, height: 4))
    }
}
