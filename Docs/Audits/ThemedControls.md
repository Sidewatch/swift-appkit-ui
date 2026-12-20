# Audit log

Last full audit: **17 Sep 2026** — every source file covered by the MECHANICAL checks below (build warnings, tests,
dead-code and risk-pattern scans, docs drift); line-by-line logic review was targeted at the areas changed since
5 Sep 2026, not the whole tree. Nothing needs re-scanning unless it changed after that date. Add a dated line under *History* when you audit again, and keep the
*Known non-issues* list current so the next pass skips them.

## What a full audit checks

1. `swift build` warnings (none allowed except those listed under known non-issues) and `swift test` green.
2. Dead code: every `func`/type/property declared once and referenced nowhere in the app or the family
   (`grep -w` across `*.swift` AND non-Swift files — selectors and MCP names live in strings). Protocol
   requirements, `override`s, `@objc` actions and public API are NOT dead because Sidewatch does not call them.
3. Risky patterns: `Timer` without `invalidate`, `addObserver(forName:)` without `removeObserver`, `as!`, `try!`
   outside literal regexes, `fatalError` outside `init?(coder:)`, `print(` outside harnesses, TODO/FIXME left behind.
4. Docs drift: every name in CLAUDE.md's module map exists; AGENTS.md mirrors CLAUDE.md; README Usage matches the API.

## Result on 17 Sep 2026

- Build: clean. Tests: green.
- Fixed: `AGENTS.md` was a copy of swift-theme-model's; it now mirrors CLAUDE.md.
- Fixed: `ThemedTableHeaderCell` added (band, hairlines, title inset + centring, pressed state, sort indicator) with pixel tests.

## Logic review — 18 Sep 2026 (every source and test file, line by line)

Nothing to fix. Checked: `ThemedSegmentBar` (the divider is skipped beside the selected pill, the
ellipsis plan never exceeds its segment, a click fires the action once and never for the current
segment), `ThemedPillButton` (`attributedTitle` set from `applyTheme` does not re-enter the `title`
observer), `ThemedTableHeaderCell` (the column-rect test, the pressed flag dropped around
`drawInterior`, the indicator read from the table's own descriptors), `ThemedScrollView.tile()`'s
`!=` guard, `ThemedSearchField`'s placeholder applied at the end of init, `EmptyStateView`'s fixed
wrap width, `FieldEditorPolicy`'s weak-keyed table, `SystemPalette`.

## Known non-issues (do not "fix" these again)

- `ThemedCheckbox.allowsVibrancy` shows as unreferenced — it is an `NSView` override AppKit reads.
- Pixel tests sample in POINTS (backing scale) and compare against the palette colour rendered through the same path — never against its hex.

## History

- 17 Sep 2026 — full audit (app + all 20 libraries), Claude with David.
- 18 Sep 2026 — logic review (every source and test file, line by line), Claude with David.
- 18 Sep 2026 — `ThemedSlider` (filled track = palette accent) and a visible disabled state on `ThemedPillButton` (40%); both tested. For the app's database view and Settings sliders, which still wore system chrome.
- 19 Sep 2026 — `ThemedSwitch`: NSSwitch has no tint API, so a gold or teal theme showed blue switches; tested incl. the painted track.
- 23 Sep 2026 — `ThemedSwitch.controlSize`: small and mini are the regular footprint scaled (0.78, 0.62) — `NSSwitch` reports one intrinsic size for every controlSize on macOS 27, so nothing can be read from it; test. The first commit of this (8823c87) went out with that test red: commit only on a green run.
- 11 Dec 2026 — a sidebar list's own selection, and a switch knob that reads. `ThemedRowView(surface: .sidebar)` fills with `palette.sidebarSelection` (default: `selection`). Where the palette names a `sidebarSelectionText` a selected sidebar row repaints its cells' labels, symbols and buttons in it, each at its own opacity, and puts each back exactly (`SelectedRowColoring`, `SelectedRowCellView`, `SelectedRowTint`); where it names none nothing is touched. Measured first in a scratch window, dark and light: an emphasized selected row keeps a label's explicit colour and paints a tinted template symbol WHITE, so a row wearing the text reports `.normal`. A bug my own test caught: a second capture while tinted took the tint for an untouched part's own colour (a symbol came back blue), fixed by recording what each part was given. `ThemedSwitch`'s knob was white on any accent; on is now `palette.onAccent`, off stays white, blended while it slides. Eleven tests; 22 mutants, all caught (the fills swapped between surfaces, the text worn on a page list or while unselected, a selection change, a new cell or a palette change not reaching the cells, either row class emphasized under a selected-row text, an older host's default taken from the accent, opacity lost, the tint recorded as a part's own, nothing put back, symbols skipped, a cell that captures nothing or ignores new colours, the knob always white, dark while off, or not the colour drawn; a cell keeping the row's colour when taken off its row, when handed out again, when its row leaves the window). The last three came from reading how the host's cells are pooled: a cell recycled while tinted would have given its next item the last item's colour, and a new colour equal to the tint could not be told from an untouched part, so the cell now drops the tint whenever it leaves a row. The older-host mutant survived the first run because the test's palette used one red for its accent and its selection; the palette now names two colours. Then the host's own gate found what none of those tests could: a table reloading ONE row (the file tree redecorating a file when git's status lands) hands the cell back in place, still in its row view; the cell dropped the tint as it should, took its new colours, and nothing told it the row was still selected, because in a layer-backed window a row view is asked to draw only when it itself needs to (probed in a scratch test: without layers the next display pass reached the row, with them none did until something else dirtied it). `prepareForReuse()` now marks the cell's row as needing display. Two more tests over a real `NSTableView` with reusable rows and cells in a layer-backed window (`SelectedRowReuseTests`: a selected row reloaded in place wears the text again by the next turn of the run loop and gets its NEW colour back when deselected; a whole reload leaves no row in another's colour), and four mutants, all caught: the row not marked, and each of the three resets removed, against these tests and the row-colour ones together. Thirteen tests and 26 mutants in all for this entry.


## PathBarView and the settings kit — 26 September 2026

Both came out of Sidewatch, whose breadcrumb bar was 533 lines and whose settings form chrome was
spread across nine files in the app target. 83 tests now.

### PathBarView

The bar's CRUMBS are here; the host's own accessory buttons stay in a subclass. Three couplings
were cut rather than carried:

- **The host lists the folder** (`childrenProvider`) and **supplies the icons**
  (`iconProvider`). The package reads no directories, so hidden files, ignore rules and sort
  order stay ONE decision, made wherever the app already shows that tree. Sidewatch's own
  ordering rule stayed app-side for exactly that reason.
- **The host adds its own menu items** (`leadingItemsProvider`). Sidewatch puts "Open as Gallery"
  at the top of a media folder's menu; nothing about that belongs in a path bar.
- **A crumb with no URL asks the host by LEVEL** (`titleSegmentMenuProvider`), which is how a
  symbol path shares a bar with a file path.

**A flaw the tests found:** the bar decided whether a crumb was a folder by calling
`resourceValues(forKeys: [.isDirectoryKey])`. That contradicted "the host does the listing", hit
the disk on the main thread whenever a menu opened, and made the answer depend on whether the
path existed — so a synthetic path in a test, or a just-deleted file in the app, silently listed
its PARENT instead of itself. `PathSegment.isDirectory` is declared by the host now.

**A second thing the tests corrected:** a folder row's action could not be asserted nil, because
AppKit substitutes its own `submenuAction:` once an item has a submenu. The real property is that
a folder does not share the FILE's action, or a click on the way to a file would open the folder.

### The settings kit

`SettingsMetrics`, `SettingsPane`, `SettingsCard`, `SettingsRowView`, `SettingsLabel`,
`SettingsSeparatorView`, `SettingsSection`, `SettingsScrollContent` and `SettingsWordListView`,
about 975 lines, none of which named an app type. Only four touched the palette at all, and
`ControlPalette` gained `pageBackground` and `cardBackground` to serve them — with protocol
defaults so existing palettes keep compiling, and a note that a host drawing forms should answer
them properly, since a card the colour of its page is not a card.

The load-bearing notes in those files travelled with them: one pane width so a page change cannot
resize the window under the pointer, a fixed row height so no row is a couple of points taller
than its neighbours, and a pane measured through its scroll content rather than by
`fittingSize`, which reports a scroll view's minimum and would measure every pane the same.
- 11 Dec 2026 — `ControlPalette.paneDivider` (the line between two panes; default `border`) and `PaneLineView`, the line a host lays out by hand between two panes: it paints the palette's pane divider over the page the host names (`backdrop`), because a host often draws nothing behind its own divider and a see-through colour would otherwise lie over whatever that is. `PaneLineViewTests` (8), read from a window's layers against the same colour drawn the same way: the divider and not the border, a see-through one over the backdrop and not what is behind, a clear one showing the backdrop, no backdrop meaning what is behind, a palette change and a new backdrop repainting, the backdrop read at each paint, an older palette's border, no backing store. Six mutants (the backdrop ignored, the border painted, no repaint on a palette change or a new backdrop, opaque whatever the alpha, a palette that names none given the row separator), all caught.
- 11 Dec 2026 (night) — a switch's knob has its own rule. Since that morning it wore `onAccent`, the rule for TEXT on the accent (dark past a luma of 0.6), and that turned the knob near black on a mid blue, where a white knob reads at 2.4 to 1 and is what a switch has: the host's owner saw it in his own theme and called it broken. Now `ControlPalette.switchKnob` (the accent's `knobOnTop`, AppKitViews): white unless white reads under 2 to 1 on the accent, then the same soft black. `onAccent` is unchanged and is for text and symbols only. `ThemedSwitchKnobTests` (4): a lime and a pale pink dark, two blues white, the mid blue whose text goes dark keeping its white knob, and the drawn pixel in each. 199 tests. 11 breaks, 11 caught (the old rule put back in three places among them).
- 12 Dec 2026 — `ThemedTextArea` added (tests: grows from 3 lines to 8 and no further, Return calls `onReturn`; mutants no-minimum, no-maximum and return-is-newline each fail). `ThemedInputField` and `ThemedStepperField` built their cell with `PaddedFieldCell()`, which starts holding the word "Field": a field nobody had filled showed it; now `PaddedFieldCell(textCell: "")` (`ThemedInputFieldTests` fails without it). `ColorPickerView`'s and `SettingsScrollContent`'s `isFlipped` are `nonisolated`: printing asks it off the main thread, where a main-actor getter traps.

## 12 Dec 2026: ThemedRoundTick

A round tick for a card list (Sidewatch's Notes panel). `ThemedRoundTickTests` (4) render it and sample the bitmap:
the accent fill, the check dark on a light accent and white on a dark one, an empty ring when off, no fill when
disabled, and a click toggling and calling the action. Mutants, each KILLED: a white check always, no fill, a filled
ring when off, a disabled tick drawn on, not a `.switch` button.

## 12 Dec 2026: ThemedSendButton

`ThemedSendButtonTests` (3): the circle in `buttonBackground` with no corner, the arrow in `buttonForeground` at the
centre, faded to `disabledAlpha` when disabled, a click sending the action. Mutants, each KILLED: the accent for the
fill, a square, no fade, an arrow in the fill colour. Under `swift test` `NSApp` is nil until
`NSApplication.shared` is touched, and no control can send its action; the click tests touch it first (the round
tick's test only passed by running after another test that had).

## 12 Dec 2026: ThemedTextArea's accessory

`accessoryView` (a send button and a picker inside the box). `testAnAccessorySitsInsideAtTheBottomRightAndTheTextStaysClearOfIt`.
Mutants, each KILLED: no room made, the old accessory left in, placed at the top, the width not given back.

- 13 Dec 2026 — KeyHintsView and KeyHint added. KeyHintsViewTests (5): a box per key before its label, a longer key a wider box, hints spaced; whole hints dropped from the end; right edge or left; colours from the palette; the box's edge drawn in the separator colour. Seven mutants caught: one box for all keys, hints cut instead of dropped, always left, the border colour as the edge, no edge stroked, boxes narrower than tall, no gap between hints.

- 13 Dec 2026 — `ControlPalette.selectionText` (default nil): a selected `ThemedRowView` on the page tells its `SelectedRowColoring` cells to wear it and stops emphasizing, as a sidebar row does with `sidebarSelectionText`. For a theme whose text cannot be read on its selection (a lime selection under white text). SidebarRowColorsTests gains one test; the mutant that ignores it on the page is caught.

- 20 Dec 2026 — `TwoLineRowCell`: a list row of two lines (a title over a quieter detail, an optional control at its end), the look of Sidewatch's commits and notes. `TwoLineRowCellTests` (4).
