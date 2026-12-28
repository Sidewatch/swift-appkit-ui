# Audit trail

What a full audit of this package checks, what the last one found, and the known non-issues to
skip. Extend this file; do not redo work recorded here.

## Extraction and first audit — 26 September 2026

These types came out of Sidewatch, where they had accumulated in the app's `Previews/` folder.
Every one is generic AppKit with no palette, no window ownership and no app type in its
signature, which is what made them extractable under the family's thin-layer rule.

### Found and fixed during the move

- **`expandEveryNode`'s repeat loop was removed.** It swept until the row count settled, on the
  stated grounds that `expandItem(nil, expandChildren: true)` only walks what the data source has
  already been asked about. A lazy fixture was written to pin that, and it showed the opposite:
  AppKit queries each newly opened node as it goes, so a source that answers its children when
  asked is fully reached in ONE pass — and a source that answers zero on the first ask is not
  opened by repeating either, because the row count does not change and the loop exits. The loop
  was defensive code for a case that does not exist, and the mutation test proved it: making it
  single-pass failed no test. It is one call now.
- **Seven dead imports per file.** The four view files each carried `DataConverter`, `WebKit`,
  `AVKit`, `PDFKit`, `CodeLanguage` and `CodeHighlighting` — residue from a one-type-per-file
  split in the app, none of them used. AppKit alone now.
- **`ZoomKeyDirection.swift` carried the wrong doc comment**, describing the scroll view and
  claiming "trackpads keep their native behaviour — two-finger scroll scrolls", which the scroll
  view had explicitly stopped doing. Rewritten to describe the enum.
- **The app's `clamped(to:)` dependency was inlined** rather than copied, so the package needs no
  helper extension and cannot collide with a host's own.

### The rig lesson, which is the important one

`NSOutlineView` measured **detached from a window** is not the same view. On the same 22,764-row
tree and the same code:

| | expand | collapse |
|---|---|---|
| detached | 0.696 s | 4.846 s |
| in a window | 0.030 s | 0.019 s |

The test fixture hosts the outline in a window for this reason. A detached measurement here would
have condemned correct code by a factor of 250.

### Deliberately NOT asserted here

The **cost** of the sweeps. Hosted in a bare window with no cell views, the unbatched per-row walk
measures as fast as the batched one, so no bound this rig can state would fail against the
quadratic version — a check that cannot fail implies coverage that is not there. Sidewatch's
`--selftest-config-views` pins it against a real tree with real cells and fails over half a
second. The batching stays on that evidence (0.39 s / 0.71 s per-row against 0.21 s / 0.24 s).

### Mutation verification

34 tests. Every behaviour was broken deliberately and the failure confirmed:

| mutant | tests that failed |
|---|---|
| the cell walk wraps instead of stopping | `testTabStopsAtBothEndsRatherThanWrapping`, `testASingleCellTableHasNowhereToGo` |
| precise deltas passed to `super` (the trackpad bug) | `testPreciseTrackpadDeltasZoomToo` |
| no detent clamp | `testOneEventCannotCrossTheWholeRange` |
| `menu(for:)` returns nil | `testARightClickYieldsAnEmptyMenuRatherThanNil` |
| the zoom keys claim any modifier combination | `testOtherModifierCombinationsAreNotClaimed` |
| the clip view does not centre | `testASmallerDocumentIsCentredOnBothAxes`, `testOnlyTheAxisWithRoomIsCentred` |
| `autoExpand` applies its limit to level 0 | `testAutoExpandAlwaysOpensTheFirstLevel` |
| `expandEveryNode` made single-pass | **none — which is why the loop was removed** |

## Known non-issues

- `ZoomingScrollViewTests` builds a stub `NSEvent` subclass to report a scrolling delta, because
  `NSEvent` cannot be constructed with one. It is fine for every path that does NOT reach
  `super.scrollWheel`; the zero-delta case does reach it and therefore uses a real `CGEvent`, or
  AppKit raises "Unrecognized event type 0".
- `CellTabbing.isEditing(_:)` ignores its argument's `tag` and asks only whether a field of this
  view holds the keyboard. That is what the retry needs, and narrowing it would require the host
  to expose its field views.


## Second wave — 26 September 2026

`NavigationHistory` + `DocumentLocation`, `NSPasteboard+Drops` and `CardGridView` followed, from
the same app. 73 tests now.

### Changed in the move

- **`NavLocation` became `DocumentLocation`.** The old name described the feature that used it;
  the type is just a file and a range.
- **The drop callback is `@MainActor`, not `@Sendable`.** The first attempt marked it `@Sendable`
  because the promise receiver delivers off the main thread — which compiled, and then made every
  caller and every test build a thread-safe sink for a value that is hopped to main anyway. The
  hop is declared instead: `readDroppedFiles` is `@MainActor` and the promise completion uses
  `Task { @MainActor in }`.
- **The drops folder is configurable.** It was hard-coded to `SidewatchDrops`; a host sets
  `NSPasteboard.dropsFolderName` once at launch, so two apps using this package cannot write into
  each other's temporary files.
- **`CardGridView` takes built cards** rather than `(String, String)` pairs and a factory. The
  package positions views; deciding what a card looks like is the host's.
- **Its metrics are parameters.** `minCardWidth`, `cardHeight` and `spacing` were constants tuned
  for one pane's stat cards.
- **Three dead imports** came out of the card grid.

### Known non-issues (second wave)

- `NSPasteboard.dropsFolderName` is `nonisolated(unsafe)`. It is written once at launch and read
  thereafter, which is the same written-once contract the family uses elsewhere; making it an
  actor would put an await in a drop handler for a string that never changes.
- The file-promise branch of `readDroppedFiles` cannot be exercised headlessly: a promise needs a
  real dragging source. The URL, image-bytes and link branches are all covered, and the promise
  branch's own delivery is the one line that differs.
- 27 Sep 2026 — the one-call helpers above arrived from the Sidewatch app and swift-themed-controls
  (which now depends on this package); 14 tests, eight mutants each failing its own test.
- 20 Oct 2026 — `CardGridView` and its tests removed: its only caller, Sidewatch's Usage dashboard, was removed. `ThemedSecureInputField` (ThemedControls) went the same way with the dashboard's Settings section.
- 27 Oct 2026 — `LargeTextView` (+Drawing, +Selection, +Find), `LargeTextLayout`, `LargeTextSource`, `LargeTextStyle`,
  `LargeTextPosition`: a read-only text of any size, only the screen read and drawn. Matches come from `matchFinder`
  per line as it draws, asked only for what a line shows (a 100 MB line costs a screen's width); `goToLine`, not
  `selectLine`, which is NSResponder's own action and won a call from another module (a crash, caught by Sidewatch's
  `--selftest-large-files`). 21 mutants on the view and the layout, all caught.
- 27 Oct 2026 — `autoExpand` opens the first level only while its roots fit the row limit. An INI file's 108,000
  sections or a JSON Lines file's 107,000 records were each expanded on their own, a row-array insert per row: 12 s
  for an 8 MB file in Sidewatch, 1.9 s after (most of it the reader). Two mutants (the old rule; the first level held
  to the limit on what it adds), both caught.
- 18 Nov 2026 — `NSImage.sharedSymbol(_:)`: one shared image per SF Symbol name. `NSImage(systemSymbolName:)` builds a new image on every call (40 µs of CPU each, measured), which was most of the app's own share of reloading a list of file rows. `SharedSymbolTests` (two), failing without the cache.
- 10 Dec 2026 — `HangingIndentTextContainer`: wrapped rows indented by an amount asked per row at layout time. Nine tests in a real `NSLayoutManager` layout (rows a line wraps onto start at the indent and first rows do not; an indented row is narrower, so nothing passes the right edge; the cap; a paragraph's `headIndent` adds on top; an edit is asked again; right-to-left untouched; the plain rectangle with no answer; setting the answer lays the text out again; `continuationIndentDidChange()` for an owner whose answers changed). Measured on the way: `NSTextContainer` answers false to `isSimpleRectangularTextContainer` for ANY subclass, so the subclass answers it. Six mutants, all caught: no indent applied, the row moved but not narrowed, the cap removed, always and never the simple rectangle, right-to-left indented too.
- 11 Dec 2026 — `TintedSplitView`: a thin divider in a colour the host names (`dividerTint`), `HiddenPaneSplitView` now one. Tried first by overriding `drawDivider(in:)`: it works, and AppKit then gives the split view a backing store its whole size (`layer.contents` non-nil), so it was dropped. What ships answers `dividerColor`, which AppKit reads when it makes a divider's layer, and repaints the layers already made when the tint changes; hooks in `layout()` and `updateLayer()` were written first and removed when a mutant without them survived every test, AppKit's own read being enough. Seven tests on the drawn pixel (a tint and a change of it, with no backing store; translucent and clear; no tint = NSSplitView's own in a dark and a light window, and white at 12 % = the dark separator; a tint named before the first layout; kept through a divider move, an appearance change, a pane hidden and shown and a redraw; a divider made later for a third pane; the hidden-pane split view tinted, its divider back with its pane). Five mutants, all caught: AppKit not told the tint, a new tint leaving the dividers already made, nothing painted, the divider drawn by the view (the backing store), the hidden-pane split view left untinted.
- 11 Dec 2026 — `NSColor.composited(over:)`: a see-through colour laid over a page, worked in sRGB components. AppKit's `blended(withFraction:of:)` answers in another colour space (magenta came back `#FF40FF`), which a painted pixel compared against a reference shows at once. `NSColorCompositeTests` (5): an opaque colour is itself, a clear one the page, half-white over black, the result's alpha over a see-through page, a colour with no sRGB form falling back. Three mutants (alpha ignored, the page laid over the colour, the answer keeping the colour's alpha), all caught.
- 11 Dec 2026 (night) — `NSColor.knobOnTop` and `knobContrastFloor` (2): a switch's knob over a track colour, white unless white reads under the floor there, then a soft black; white for a colour with no sRGB form. Not `textOnTop`: a knob is a shape with a shadow and reads at far less contrast than text. `NSColorContrastTests` holds both sides of the floor (`#b7b7b7` at 2.01 to 1 is white, `#b8b8b8` at 1.98 is not) and the accent on which the two rules part.
- 12 Dec 2026 — `FlowView`'s, `ImageComparisonView`'s and `LargeTextView`'s `isFlipped` are `nonisolated`: printing lays a window's views out on the print operation's thread, where a main-actor getter traps (Sidewatch's PDF crash of this date).
- 28 Dec 2026 — `NSEvent.wheelTravel(perLine:)`: a notched wheel reports lines, and a view that read them as points crept. `NSPasteboard.readImages(extensions:receive:)`: images on a drag or the clipboard, files first, then promises, then bytes; on a paste, text comes before bytes. Six mutants, all caught.
