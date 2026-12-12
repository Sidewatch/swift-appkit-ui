//
//  KeyHint.swift
//  ThemedControls
//
//  One keyboard hint: the keys to press and what they do.
//
//  Created by David Sherlock on 12/13/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

/// One keyboard hint for ``KeyHintsView``: the keys, each drawn in its own small box, then what they do.
public struct KeyHint: Equatable, Sendable {
    /// The keys, as printed on them: `["↑", "↓"]`, `["↩"]`, `["esc"]`.
    public var keys: [String]
    /// What they do: "Navigate", "Open".
    public var label: String

    public init(keys: [String], label: String) {
        self.keys = keys
        self.label = label
    }
}
