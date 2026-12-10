//
//  HangingIndentTextContainerTests.swift
//  AppKitViewsTests
//
//  Wrapped rows start where the container's owner says, measured in a real TextKit 1 layout.
//
//  Created by David Sherlock on 12/10/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import XCTest
@testable import AppKitViews

/// `HangingIndentTextContainer`, laid out by `NSLayoutManager` and measured by where the glyphs land.
@MainActor
final class HangingIndentTextContainerTests: XCTestCase {
    private let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    private var cell: CGFloat { ("0" as NSString).size(withAttributes: [.font: font]).width }

    /// One laid-out text: the storage, its layout manager and the container, 40 cells wide.
    private struct Laid {
        let storage: NSTextStorage
        let layout: NSLayoutManager
        let container: HangingIndentTextContainer

        /// Each row in order: the character it starts at and the x of its first glyph.
        @MainActor var rows: [(start: Int, x: CGFloat)] {
            layout.ensureLayout(for: container)
            var out: [(Int, CGFloat)] = []
            layout.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: layout.numberOfGlyphs)) { rect, _, _, glyphs, _ in
                let start = self.layout.characterIndexForGlyph(at: glyphs.location)
                out.append((start, rect.minX + self.layout.location(forGlyphAt: glyphs.location).x))
            }
            return out
        }
    }

    private func lay(
        _ text: String, headIndent: CGFloat = 0, direction: NSWritingDirection = .natural, indent: ((Int) -> CGFloat)?
    ) -> Laid {
        let style = NSMutableParagraphStyle()
        style.headIndent = headIndent
        style.baseWritingDirection = direction
        let storage = NSTextStorage(string: text, attributes: [.font: font, .paragraphStyle: style])
        let layout = NSLayoutManager()
        let container = HangingIndentTextContainer(size: NSSize(width: cell * 40, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        container.continuationIndent = indent
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        return Laid(storage: storage, layout: layout, container: container)
    }

    /// Eight cells for every row that does not start a line of `text`.
    private func eightCells(for text: String) -> (Int) -> CGFloat {
        let ns = text as NSString
        let cell = cell
        return { index in ns.lineRange(for: NSRange(location: index, length: 0)).location == index ? 0 : cell * 8 }
    }

    private let long = String(repeating: "word ", count: 30)

    func testRowsALineWrapsOntoStartAtTheIndentAndFirstRowsDoNot() {
        let text = long + "\n" + long
        let rows = lay(text, indent: eightCells(for: text)).rows
        let second = (long as NSString).length + 1
        XCTAssertGreaterThan(rows.count, 4, "both lines wrapped")
        for row in rows {
            let startsLine = row.start == 0 || row.start == second
            XCTAssertEqual(row.x, startsLine ? 0 : cell * 8, accuracy: 0.01, "the row at \(row.start)")
        }
    }

    func testAnIndentedRowIsNarrowerSoTheTextStillFitsTheContainer() {
        let text = long
        let plain = lay(text, indent: nil)
        let hung = lay(text, indent: eightCells(for: text))
        XCTAssertGreaterThan(hung.rows.count, plain.rows.count, "narrower rows hold fewer words, so there are more of them")
        hung.layout.ensureLayout(for: hung.container)
        XCTAssertLessThanOrEqual(hung.layout.usedRect(for: hung.container).maxX, cell * 40 + 0.5, "nothing runs past the right edge")
    }

    func testWithNoIndentAnswerTheContainerIsThePlainRectangle() {
        let plain = lay(long, indent: nil)
        XCTAssertTrue(plain.container.isSimpleRectangularTextContainer, "TextKit's fast path stays")
        XCTAssertTrue(plain.rows.allSatisfy { $0.x == 0 })
        XCTAssertFalse(lay(long, indent: { _ in 0 }).container.isSimpleRectangularTextContainer, "with an answer, TextKit must ask per row")
    }

    func testAnIndentIsCappedAtAShareOfTheWidth() {
        let wide = lay(long, indent: { $0 == 0 ? 0 : 10_000 })
        let rows = wide.rows
        XCTAssertGreaterThan(rows.count, 2)
        XCTAssertEqual(rows[1].x, (cell * 40 * 0.5).rounded(.down), accuracy: 0.01, "half the width at most, so the line can still wrap")
    }

    func testAParagraphsOwnHeadIndentIsAddedOnTop() {
        let text = long
        let rows = lay(text, headIndent: cell * 4, indent: eightCells(for: text)).rows
        XCTAssertEqual(rows[0].x, 0, accuracy: 0.01)
        XCTAssertEqual(rows[1].x, cell * 12, accuracy: 0.01, "eight cells from the container, four from the paragraph style")
    }

    func testARightToLeftLineIsLeftAsTheContainerLaysItOut() {
        let text = long
        let plain = lay(text, direction: .rightToLeft, indent: nil).rows
        let hung = lay(text, direction: .rightToLeft, indent: eightCells(for: text)).rows
        XCTAssertGreaterThan(plain.count, 2)
        XCTAssertEqual(hung.map(\.start), plain.map(\.start), "the rows break where they did: nothing was taken from their width")
    }

    func testSettingTheAnswerLaysTheTextOutAgain() {
        let text = long
        let laid = lay(text, indent: nil)
        XCTAssertEqual(laid.rows[1].x, 0, accuracy: 0.01, "laid out as the plain rectangle first")
        laid.container.continuationIndent = eightCells(for: text)
        XCTAssertEqual(laid.rows[1].x, cell * 8, accuracy: 0.01, "nothing else was invalidated: the setter did it")
        laid.container.continuationIndent = nil
        XCTAssertEqual(laid.rows[1].x, 0, accuracy: 0.01, "and taking the answer away puts the rows back")
    }

    func testAnOwnerWhoseAnswersChangedSaysSo() {
        let text = long
        let cell = cell
        final class Amount: @unchecked Sendable { var cells: CGFloat = 8 }
        let amount = Amount()
        let laid = lay(text, indent: { $0 == 0 ? 0 : amount.cells * cell })
        XCTAssertEqual(laid.rows[1].x, cell * 8, accuracy: 0.01)
        amount.cells = 4
        XCTAssertEqual(laid.rows[1].x, cell * 8, accuracy: 0.01, "TextKit keeps the rows it has: the container cannot see the change")
        laid.container.continuationIndentDidChange()
        XCTAssertEqual(laid.rows[1].x, cell * 4, accuracy: 0.01, "asked again once told")
    }

    func testEditingALinesIndentMovesItsWrappedRows() {
        let text = long
        let laid = lay(text, indent: nil)
        // The owner's answer reads the text as it is now: the count of leading spaces.
        let cell = cell
        laid.container.continuationIndent = { [storage = laid.storage] index in
            let ns = storage.string as NSString
            let line = ns.lineRange(for: NSRange(location: index, length: 0))
            guard line.location != index else { return 0 }
            var spaces = 0
            while line.location + spaces < ns.length, ns.character(at: line.location + spaces) == 0x20 { spaces += 1 }
            return CGFloat(spaces) * cell
        }
        laid.layout.invalidateLayout(forCharacterRange: NSRange(location: 0, length: laid.storage.length), actualCharacterRange: nil)
        XCTAssertEqual(laid.rows[1].x, 0, accuracy: 0.01)
        laid.storage.replaceCharacters(in: NSRange(location: 0, length: 0), with: "      ")
        XCTAssertEqual(laid.rows[1].x, cell * 6, accuracy: 0.01, "the edited line is laid out again and asked again")
    }
}
