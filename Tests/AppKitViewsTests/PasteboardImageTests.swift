//
//  PasteboardImageTests.swift
//  AppKitViewsTests
//
//  Which drops and pastes are images, and that every image of one is handed over.
//
//  Created by David Sherlock on 12/28/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
import AppKit
@testable import AppKitViews

/// `NSPasteboard.readImages` and the two questions a target asks first.
@MainActor final class PasteboardImageTests: XCTestCase {
    private let extensions: Set<String> = ["png", "jpg"]
    private var board: NSPasteboard!

    override func setUp() {
        super.setUp()
        board = NSPasteboard(name: NSPasteboard.Name("AppKitViewsImageTests-\(UUID().uuidString)"))
        board.clearContents()
    }

    override func tearDown() { board.releaseGlobally(); super.tearDown() }

    private func read() -> [PasteboardImage] {
        var images: [PasteboardImage] = []
        board.readImages(extensions: extensions) { images += $0 }
        return images
    }

    /// A file as Finder's ⌘C writes it: the address, and the file's name as text.
    private func finderItem(_ path: String) -> NSPasteboardItem {
        let url = URL(fileURLWithPath: path)
        let item = NSPasteboardItem()
        item.setString(url.absoluteString, forType: .fileURL)
        item.setString(url.lastPathComponent, forType: .string)
        return item
    }

    func testEveryDraggedImageFileIsHandedOverInOneCall() {
        board.writeObjects([URL(fileURLWithPath: "/tmp/a.png") as NSURL, URL(fileURLWithPath: "/tmp/B.JPG") as NSURL])
        XCTAssertTrue(board.holdsImagesToDrop(extensions: extensions))
        var calls = 0
        XCTAssertTrue(board.readImages(extensions: extensions) { _ in calls += 1 })
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(read(), [.file(URL(fileURLWithPath: "/tmp/a.png")), .file(URL(fileURLWithPath: "/tmp/B.JPG"))])
    }

    func testAMixedDropIsNotImages() {
        board.writeObjects([URL(fileURLWithPath: "/tmp/a.png") as NSURL, URL(fileURLWithPath: "/tmp/b.txt") as NSURL])
        XCTAssertFalse(board.holdsImagesToDrop(extensions: extensions))
        XCTAssertFalse(board.holdsImagesToPaste(extensions: extensions))
        XCTAssertEqual(read(), [])
    }

    /// Finder writes the name as text beside the file; the file is what was copied.
    func testAFileCopiedInFinderPastesAsAnImage() {
        board.writeObjects([finderItem("/tmp/a.png")])
        XCTAssertNotNil(board.string(forType: .string))
        XCTAssertTrue(board.holdsImagesToPaste(extensions: extensions))
        XCTAssertEqual(read(), [.file(URL(fileURLWithPath: "/tmp/a.png"))])
    }

    func testAScreenshotOnTheClipboardIsItsBytes() {
        board.setData(Data([1, 2, 3]), forType: .png)
        XCTAssertTrue(board.holdsImagesToDrop(extensions: extensions))
        XCTAssertTrue(board.holdsImagesToPaste(extensions: extensions))
        XCTAssertEqual(read(), [.png(Data([1, 2, 3]))])
    }

    /// Copied text often carries a picture of itself: ⌘V must still paste the text.
    func testTextOutranksImageBytesOnAPaste() {
        board.setString("a cell", forType: .string)
        board.setData(Data([1, 2, 3]), forType: .png)
        XCTAssertFalse(board.holdsImagesToPaste(extensions: extensions))
    }

    func testTextAndLinksAreNotImages() {
        board.setString("hello", forType: .string)
        XCTAssertFalse(board.holdsImagesToDrop(extensions: extensions))
        board.clearContents()
        board.writeObjects([URL(string: "https://example.com/a.png")! as NSURL])
        XCTAssertFalse(board.holdsImagesToDrop(extensions: extensions), "a link is not a file")
        XCTAssertEqual(read(), [])
    }
}
