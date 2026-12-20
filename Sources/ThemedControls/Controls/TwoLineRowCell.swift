//
//  TwoLineRowCell.swift
//  ThemedControls
//
//  A list row of two lines: what it is, and a quieter line of facts about it.
//
//  Created by David Sherlock on 12/20/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import AppKitViews

/// A list row of two lines: a title, and under it a quieter line of facts (`5026b57 · Ada · 28 min ago`). Each stays on
/// one line and is cut at its end; an optional control sits at the right, the text kept clear of it. One look for
/// every such list, at ``rowHeight``. In a `ThemedRowView` the selection's text colour reaches both lines, the facts
/// still the quieter (``SelectedRowCellView``).
public final class TwoLineRowCell: SelectedRowCellView {
    /// The height a list gives these rows.
    public static let rowHeight: CGFloat = 46
    /// How far the facts stand back from the title's colour.
    static let detailOpacity: CGFloat = 0.5
    /// How far a dimmed row's title does.
    static let dimmedOpacity: CGFloat = 0.55

    /// The first line.
    public let titleLabel: NSTextField
    /// The line of facts under it.
    public let detailLabel: NSTextField

    /// A row saying `title` over `detail`, in `color` (the sidebar's text unless given); `dimmed` for an item that is
    /// done with or cannot be used. `accessory` goes at the right, centred. `detailLabel` stands in for the plain line of
    /// facts: a host's own label, for facts in several colours or one that can be clicked; it keeps its font and colours.
    public init(
        title: String, detail: String = "", color: NSColor? = nil, dimmed: Bool = false, accessory: NSView? = nil,
        detailLabel: NSTextField? = nil
    ) {
        let color = color ?? ThemedControls.palette.sidebarText
        titleLabel = .label(
            title, font: .systemFont(ofSize: 12, weight: .medium), color: dimmed ? color.withAlphaComponent(Self.dimmedOpacity) : color,
            lineBreak: .byTruncatingTail)
        self.detailLabel =
            detailLabel
            ?? .label(
                detail, font: .systemFont(ofSize: 10.5), color: color.withAlphaComponent(Self.detailOpacity), lineBreak: .byTruncatingTail)
        super.init(frame: .zero)
        addSubviewsForAutoLayout(titleLabel, self.detailLabel)
        var trailing = trailingAnchor
        if let accessory {
            addSubviewsForAutoLayout(accessory)
            trailing = accessory.leadingAnchor
            // It keeps its own width: an image view would stretch over the title's room instead.
            accessory.setContentHuggingPriority(.required, for: .horizontal)
            NSLayoutConstraint.activate([
                accessory.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
                accessory.centerYAnchor.constraint(equalTo: centerYAnchor),
            ])
        }
        for label in [titleLabel, self.detailLabel] {
            label.usesSingleLineMode = true
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
                label.trailingAnchor.constraint(equalTo: trailing, constant: -8),
            ])
        }
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            self.detailLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),
        ])
    }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError() }

    /// `text` on one line: its lines' words one after another, as a title shows something written on several.
    public static func oneLine(_ text: String) -> String {
        text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(
            separator: " ")
    }
}
