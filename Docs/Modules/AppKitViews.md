# Swift AppKit Views

Small AppKit view behaviours with no palette and no opinions: an outline that opens as far as it
stays readable, a keyboard walk across a table's editable cells, and a zoomable, pannable image
surface. Module `AppKitViews`; `swift test` is the whole check.

- Swift 6 language mode, tools 6.2, macOS 14+, AppKit only — no dependencies.
- Part of the Sidewatch package family; every package follows the same layout and PR rules.

## What is here

### Outlines

```swift
outline.autoExpand(rowLimit: 400)   // open level by level while the result still fits
outline.expandEveryNode()           // open everything
outline.collapseEveryNode()         // close everything
```

`autoExpand` opens a level **whole or not at all**, so the depth you see is even rather than
depending on which branch the walk reached first, and the first level always opens however large
it is — a tree whose roots are closed says nothing. Both sweeps batch their updates and drop the
row animation: walking row by row re-sets the outline's row map per call, which is quadratic and
measured as a visible stall on a 22,000-row document.

`RecyclingOutlineView.leafIconCentre` stands a leaf row's icon in the chevron column, for a tree that draws no
folder icons: set it to where the icon is centred in its cell and a row that cannot expand starts its cell (in the
outline column only) far enough left that the icon sits centred where a folder's chevron does at that level, so the
names at a level line up. `chevronCentreBeforeCell` is AppKit's chevron position, measured (6.5 pt).

`ExpandableTree` is the protocol a host adopts so one Expand All / Collapse All command can act on
whichever tree is in front without knowing what any of them are showing.

### Companion windows

```swift
let companion = CompanionWindowController(
    hosting: panel.view, title: "Terminal — myapp", frame: savedFrame, defaultFrame: beside, minSize: NSSize(width: 360, height: 200))
companion.onCloseRequest = { dockItBack() }    // the red button asks; it does not close
companion.showWindow(nil)
// later
let view = companion.release()                 // the same view, out of the closed window
```

The view moves rather than being copied, so what it holds — a running shell, its scrollback —
comes along and goes back intact. The red button never closes a window still holding the view:
the host decides (dock it back, hide it) and calls `release()`. `frameDescriptor` is the frame to
keep across launches.

### Tables

```swift
extension MyTable: CellTabbing {
    var editableCells: [CellPosition] { … }        // reading order
    func beginEditing(_ position: CellPosition) { … }
}
if let next = table.cell(after: here, forward: true) { table.beginEditingWhenReady(next) }
```

AppKit's key-view loop does not join up text fields inside table rows, so Tab out of one commits
it and lands somewhere else entirely. The table answers where its editable cells are and this
walks them. Two rules are deliberate: the walk **stops at both ends** rather than wrapping, so a
held Tab cannot silently start over at the top; and `beginEditingWhenReady` retries once, because
committing an edit usually rebuilds the rows and throws away the view the move was aimed at.

```swift
func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
    tableView.reusableView { MyRowView() }             // variant: "header" for a second kind
}
let outline = RecyclingOutlineView()                  // or subclass it
```

Return every custom row view through `reusableView`. A row view built afresh on each call is
never released after it scrolls off screen: the table parks it in its row-view purgatory, and only
a row handed back out of `makeView(withIdentifier:owner:)` and returned again leaves it. Measured
on a 400-row list scrolled 300 times, 6,874 of 6,897 fresh row views were still alive; through the
helper, 23 were built. A reload is not the leak, scrolling is (`scrollRowToVisible` included).
Dequeuing the parked row and dropping it does not release it either.

Cells that are replaced while their row stays (a scroll that reuses the row, a
`reloadData(forRowIndexes:columnIndexes:)`) come through `reusableView` too: each cell a row ever
hosted leaves three dependency records on the row that nothing removes while the row lives, about
300 of each per row after 300 placements of fresh cells against one with reused cells.

Every outline is a `RecyclingOutlineView`. A plain `NSOutlineView` builds a new disclosure button
for each expandable row it places after a reload and keeps the old ones: 200 reloads of a tree with
8 expandable rows left 1,608 buttons alive. The subclass answers AppKit's request for a button with
one it handed out before that is no longer in a row (16 built for the same run).

AppKit pools the buttons of rows that scroll away as well, and that pool goes on listing a button
the subclass has since put in another row. With none of its own to spare, the subclass asks AppKit,
and takes the answer only when the button is in no row: one taken out of a row leaves that folder
with no chevron (it used to happen whenever more folders came on screen than buttons had been built).

### Split views with a pane that hides

```swift
let region = HiddenPaneSplitView()
region.dividerStyle = .thin
region.addSubview(editor)
region.addSubview(terminal)
terminal.isHidden = true
region.adjustSubviews()      // the editor takes the room, and no line is left
```

NSSplitView collapses a hidden pane but keeps its divider. A thin divider is a layer of its own that
moves only when the split view lays out, so after `adjustSubviews()` it stays where the pane's edge
was, a line across the pane that took the room; laid out, it parks at the near edge, inside the
visible pane, when the hidden pane is the first. `HiddenPaneSplitView` gives the divider no thickness
while any pane is hidden and lays itself out after every adjustment.

### A divider in your own colour

```swift
let split = TintedSplitView()            // HiddenPaneSplitView is one too
split.dividerStyle = .thin
split.dividerTint = palette.paneDivider  // translucent is fine; .clear hides the line, and it still drags
```

`NSSplitView` draws a thin divider in the system's separator and has no property for it. `TintedSplitView`
answers `dividerColor` with the tint, which AppKit reads when it makes a divider's layer, and repaints the
layers already there when the tint changes. `nil` gives the system's own back. It does not override
`drawDivider(in:)`: AppKit gives a split view that does a backing store as large as the whole split view.

### Images

```swift
let scroll = ZoomingScrollView()
scroll.contentView = CenteringClipView()
scroll.documentView = PannableImageView()
scroll.allowsMagnification = true
```

The wheel zooms at the pointer on **every** device — precise trackpad deltas smoothly, wheel
detents in clamped steps — the clip view keeps a small document centred rather than in the
bottom-left corner, and the image view pans under a drag with the hand cursor. `ZoomKeyView` is a
container that answers ⌘= / ⌘- / ⌘0 before the main menu, so its content zooms while it is on
screen and a menu item bound to the same keys keeps working when it is not.

### Comparing two pictures

`ImageComparisonView` shows two versions of a picture three ways: side by side with captions, swiped (both in one
frame, a divider the pointer drags or ←/→ moves), or the changes (the after dimmed, the changed pixels in a
colour from a white-on-black mask such as swift-media-kit's ImageCompare makes). Pictures keep their shape, small
ones are enlarged up to 16× without smoothing so pixels stay square, and a checkerboard shows through clear
pixels. Either side may be nil (an added or deleted file). The host gives the colours and the words:

```swift
let view = ImageComparisonView(colors: ImageComparisonColors(
    background: bg, checkerLight: light, checkerDark: dark, divider: accent, change: removed, caption: muted))
view.oldImage = before; view.newImage = after; view.changeMask = difference.mask
view.captions = ("HEAD · 64×64 · 4 KB", "Working tree · 64×64 · 3 KB")
view.mode = .swipe
```

### Text of any size

`LargeTextView` shows a read-only text of any size: it reads only the lines on screen from a `LargeTextSource` (a
protocol over line ranges and bytes, so the view holds no text of its own) and draws them with Core Text in one
monospaced font. It scrolls by line, not by point, with its own scrollers (`LargeTextLayout` is the arithmetic), and a
line too long to decode whole is read only as far as the screen shows it. A gutter numbers the lines; the mouse and
the keyboard select; ⌘C copies up to `copyLimit` and says when a selection is larger. A search marks what it finds by
answering `matchFinder` for each line as it draws, so it never has to hold every match, and moves with `showMatch(_:)`;
`selectionBytes` is where the next search starts. A source still finding its lines, or growing, calls
`sourceDidGrow()`, and a view resting at the last line follows it down.

```swift
let view = LargeTextView()
view.style = LargeTextStyle(font: font, text: fg, background: bg, lineNumbers: muted, gutter: bg,
    selection: sel, match: mark, currentMatch: current)
view.source = file                       // a LargeTextSource
view.matchFinder = { bytes in matches(in: bytes) }
view.showMatch(found)                    // revealed, selected, the current one
view.goToLine(41)                        // 0-based, selected, in the middle
```

### Wrapped rows that keep their indent

`HangingIndentTextContainer` is a TextKit 1 text container that starts the rows a long line wraps
onto where its owner says: under a code line's own indentation, under a list item's text. A
paragraph style's `headIndent` does this for one fixed amount; a different amount per line would
need a style on every line. This asks during layout instead, once per row, so nothing is stored and
an edited line is simply asked again. With no answer set it is the plain rectangle, and TextKit
keeps its fast path.

```swift
let container = HangingIndentTextContainer(size: size)
container.continuationIndent = { [weak self] index in
    self?.isFirstRowOfItsLine(index) == true ? 0 : self?.indentOfLine(containing: index) ?? 0
}
```

The closure runs for every row, so it must be cheap: look the line's start up, never walk back
through a long line to find it. An indent is capped at `maximumIndentShare` of the width (half).
Setting the closure lays the text out again; when only its answers change (a setting, the
document's language), say so with `continuationIndentDidChange()`.

### Tooltips

`LateToolTip` covers a view's bounds with a tooltip whose words are asked for only when AppKit is
about to show it, so a list can offer text that costs a process or a file read without paying for it
on every row it lays out. It follows the view as it resizes and touches only its own rectangle.
AppKit does not retain a tooltip's owner, so the caller keeps it:

```swift
lateTip?.remove()
lateTip = dimmed ? LateToolTip(on: cell) { ignoreReason(for: item) } : nil
```

### Quick Look

`QuickLookSession` is Finder's Space for a view that lists files: the system Quick Look panel over
the selection, following it as the arrow keys move. The panel finds its controller through the
responder chain, so the view keeps the three controller methods and hands them to the session:

```swift
lazy var quickLook = QuickLookSession { [weak self] in self?.selectedURLs ?? [] }

nonisolated override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { true }
nonisolated override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
    MainActor.assumeIsolated { quickLook.begin(panel) }
}
nonisolated override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
    MainActor.assumeIsolated { quickLook.end(panel) }
}

// Space: quickLook.toggle()   a selection change: quickLook.reload()
quickLook.onKey = { event in /* arrows move the selection, Space closes */ false }
```

`reload()` does nothing while the panel shows the same files, so a playing movie is not restarted.

## One-call helpers

The idioms every AppKit screen otherwise spells out, one extension each:

| Helper | Replaces |
|---|---|
| `addSubviewsForAutoLayout(_:)`, `addPinnedSubview(_:insets:edges:)` | the autoresizing-mask line + `addSubview` |
| `pinEdges(to:insets:edges:priority:)`, `edgeConstraints(to:…)`, `pinSize`, `pinCenter` | four anchor constraints and their `activate` (views or layout guides) |
| `NSTextField.label(_:font:color:lineBreak:alignment:)` | a label and its four style lines |
| `NSImage.symbol(_:pointSize:weight:description:)`, `menuSymbol(_:)` | a symbol and its configuration; the 14-pt menu glyph |
| `NSFont.mono(_:weight:)`, `monoDigits(_:weight:)` | `monospacedSystemFont(ofSize:weight:)` and its digit twin |
| `styleLayer(background:cornerRadius:borderColor:borderWidth:masksToBounds:)` | `wantsLayer` and the layer properties |
| `NSAlert(message:information:style:buttons:)`, `runConfirmed()` | building an alert line by line and comparing its response |
| `NSEvent.wheelTravel(perLine:)` | points to scroll for a wheel event: a notched wheel's lines at 40 pt each (one line at least per notch), a trackpad's own points |
| `NSPasteboard.readImages(extensions:receive:)` | the images on a drag or the clipboard, as files or PNG bytes; `holdsImagesToDrop(extensions:)` and `holdsImagesToPaste(extensions:)` ask first |
| `NSPasteboard.copy(_:)` | `clearContents()` + `setString(_:forType:)` |
| `NSMenu.addItem(_:action:target:symbol:key:represented:)` | building, targeting and glyphing a menu item |
| `NSMenu.hideRedundantSeparators()` | the separators hidden items leave first, last or twice in a row |
| `NSColor.blended(_:toward:)`, `NSImage.tinted(_:)` | lifting a surface off a background; painting a template |
| `NSColor.composited(over:)` | a see-through colour laid over a page, exact in sRGB (an opaque colour comes back itself) |
| `NSColor.contrastRatio(with:)`, `relativeLuminance` | WCAG contrast: whether a colour would vanish against a background |
| `disableSystemTextIntelligence()`, `FieldEditorPolicy` | Writing Tools, autocorrect and predictions off, per view and per window |
| `containsKeyboardFocus` | `window?.firstResponder as? NSView` and an `isDescendant(of:)` test |
| `stepMagnification(_:)`, `fitMagnification(to:allowEnlarge:)` | zoom steps, and a ⌘0 fit that measures the area the scrollers leave instead of the clip view |
| `TabStripLayout` | a tab strip's origins, hit test, drop slot while dragging, and reveal scroll |
| `EdgeDrag` | a pane's size while its edge is dragged (by direction, clamped) |

## Notes worth knowing

- `allowsMagnification` governs **programmatic** magnification too. With it false, assigning
  `magnification` is silently ignored — size the document to the viewport instead.
- `ZoomKeyView.menu(for:)` returns an **empty** menu, never nil. Returning nil lets a right-click
  climb the responder chain to whatever sits beneath, which is how a text editor's Cut / Go to
  Definition menu ends up opening over an image.
- Measure an outline **in a window**. Detached, `NSOutlineView` takes a pathological path through
  its row bookkeeping — the same 22,764-row sweep costs 0.70 s / 4.85 s detached against
  0.030 s / 0.019 s hosted.

## Licence

MIT.
