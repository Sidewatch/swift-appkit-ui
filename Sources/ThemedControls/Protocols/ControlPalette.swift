//
//  ControlPalette.swift
//  ThemedControls
//
//  The colours and fonts every themed control reads, supplied by the host app's theme.
//
//  Created by David Sherlock on 9/5/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import AppKitViews

/// What a themed control needs to know about the current theme. The host installs one as
/// `ThemedControls.palette` and posts `ThemedControls.paletteDidChange` when it changes;
/// every control reads the palette live, so a theme switch is one repaint away.
public protocol ControlPalette: Sendable {
    /// Whether the theme is dark — picks scroller knob styles and blend directions.
    var isDark: Bool { get }
    /// The theme's accent: selected segments, a switch or checkbox when on, slider fills.
    var accent: NSColor { get }
    /// Primary text.
    var foreground: NSColor { get }
    /// The fill behind a selected row.
    var selection: NSColor { get }
    /// The fill behind a selected row of a list that stands on the sidebar surface.
    var sidebarSelection: NSColor { get }
    /// What the text and symbols of such a row wear; nil where a selected row keeps the colours it had.
    var sidebarSelectionText: NSColor? { get }
    /// What the text and symbols of a selected row of a list on the page wear; nil where such a row keeps the colours
    /// it had. A palette answers it where its own text cannot be read on its selection.
    var selectionText: NSColor? { get }
    /// The sidebar surface; also group-row bands.
    var sidebarBackground: NSColor { get }
    /// Secondary text on the sidebar surface, such as placeholders and glyphs.
    var sidebarText: NSColor { get }
    /// Text on the status bar and table headers.
    var statusText: NSColor { get }
    /// The recessed outline at a surface's edge.
    var border: NSColor { get }
    /// Hairlines between rows and dividers inside a raised surface.
    var rowSeparator: NSColor { get }
    /// The line between two panes: a split's divider, the seam beside a preview. It may be translucent, and
    /// a clear one hides the line.
    var paneDivider: NSColor { get }
    /// Text that should recede: placeholders, hints, a pop-up's secondary label.
    var mutedText: NSColor { get }
    /// The status bar's background, also used for table headers.
    var statusBackground: NSColor { get }

    /// The page a settings form sits on.
    var pageBackground: NSColor { get }
    /// A card raised off that page. It must differ from `pageBackground` or the cards vanish.
    var cardBackground: NSColor { get }
    /// The small UI font (captions, secondary buttons).
    var smallFont: NSFont { get }
    /// The fill of a surface's main button (`ThemedPillButton.prominent`, a guide's Continue).
    var buttonBackground: NSColor { get }
    /// The text on that button; it must read on `buttonBackground`.
    var buttonForeground: NSColor { get }
    /// The opaque fill of every other button (a quiet `ThemedPillButton`).
    var secondaryButtonBackground: NSColor { get }
    /// The text on those buttons; it must read on `secondaryButtonBackground`.
    var secondaryButtonForeground: NSColor { get }
    /// A surface lifted off the background: the foreground blended in by `dark` on a dark
    /// theme and by `light` on a light one (chips, fields, segment bars).
    func elevatedSurface(dark: CGFloat, light: CGFloat) -> NSColor
}

/// Defaults for the settings-form surfaces.
extension ControlPalette {
    /// Defaults so an existing palette keeps compiling. A host that draws settings forms should
    /// answer properly: a card the same colour as its page is not a card.
    public var pageBackground: NSColor { statusBackground }
    /// Defaults to the sidebar surface; see `pageBackground`.
    public var cardBackground: NSColor { sidebarBackground }
    /// Defaults to `selection`, so an existing palette keeps compiling and its lists select alike.
    public var sidebarSelection: NSColor { selection }
    /// Defaults to nil: a selected row keeps its own colours.
    public var sidebarSelectionText: NSColor? { nil }
    /// Defaults to nil: a selected row on the page keeps its own colours.
    public var selectionText: NSColor? { nil }
    /// Defaults to `border`, so an existing palette keeps compiling and its pane lines stay as they were.
    public var paneDivider: NSColor { border }
    /// Text and symbols drawn ON the accent (a selected segment's title, a selected page's name): the accent's `textOnTop`.
    public var onAccent: NSColor { accent.textOnTop }
    /// A switch's knob when on, over the accent: the accent's `knobOnTop` (white, or a soft black where white is lost).
    public var switchKnob: NSColor { accent.knobOnTop }
    /// Defaults to the accent, so an existing palette keeps compiling; a host whose theme names a
    /// button colour should answer with it.
    public var buttonBackground: NSColor { accent }
    /// Defaults to `onAccent`; see `buttonBackground`.
    public var buttonForeground: NSColor { onAccent }
    /// Defaults to an opaque surface a step off the page (`elevatedSurface(dark: 0.22, light: 0.16)`).
    public var secondaryButtonBackground: NSColor { elevatedSurface(dark: 0.22, light: 0.16) }
    /// Defaults to the text colour.
    public var secondaryButtonForeground: NSColor { foreground }
}
