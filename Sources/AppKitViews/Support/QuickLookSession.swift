//
//  QuickLookSession.swift
//  AppKitViews
//
//  Finder's Space: the system Quick Look panel over a view's selected files.
//
//  Created by David Sherlock on 12/10/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import Quartz

/// The Quick Look panel's data source and delegate for one view that lists files.
///
/// The panel finds its controller through the responder chain, so the view keeps the three
/// controller methods and hands them here (AppKit declares them without an actor and calls them
/// on the main thread):
///
/// ```swift
/// nonisolated override func acceptsPreviewPanelControl(_ panel: QLPreviewPanel!) -> Bool { true }
/// nonisolated override func beginPreviewPanelControl(_ panel: QLPreviewPanel!) {
///     MainActor.assumeIsolated { quickLook.begin(panel) }
/// }
/// nonisolated override func endPreviewPanelControl(_ panel: QLPreviewPanel!) {
///     MainActor.assumeIsolated { quickLook.end(panel) }
/// }
/// ```
///
/// Space calls ``toggle()``; a selection change calls ``reload()``, so the panel follows the
/// arrow keys like Finder's. Keys pressed while the panel is in front go to ``onKey`` first.
@MainActor
public final class QuickLookSession: NSObject, @preconcurrency QLPreviewPanelDataSource, @preconcurrency QLPreviewPanelDelegate {

    /// The files to show, the first one shown first: read on ``begin(_:)`` and ``reload()``.
    public var files: () -> [URL]
    /// A key pressed while the panel is in front (an arrow moving the selection, Space closing
    /// it); return true when handled, and the panel ignores it.
    public var onKey: ((NSEvent) -> Bool)?
    /// Where a file sits on screen, for the panel's zoom in and out; nil for a plain fade.
    public var sourceFrame: ((URL) -> NSRect?)?

    /// What the panel is showing now.
    public private(set) var items: [URL] = []
    /// The panel while this session controls it.
    public private(set) weak var panel: QLPreviewPanel?

    /// A session over `files`.
    public init(files: @escaping () -> [URL]) {
        self.files = files
    }

    /// True while the panel is on screen and showing this session's files.
    public var isShowing: Bool { panel?.isVisible == true }

    /// Opens the panel, or closes it when it is open. The panel asks the responder chain for its
    /// controller, so the view holding this session must be the key window's first responder.
    public func toggle() {
        guard let shared = QLPreviewPanel.shared() else { return }
        if shared.isVisible {
            shared.orderOut(nil)
        } else {
            shared.makeKeyAndOrderFront(nil)
        }
    }

    /// The panel took this session as its controller.
    public func begin(_ panel: QLPreviewPanel) {
        self.panel = panel
        panel.dataSource = self
        panel.delegate = self
        reload()
    }

    /// The panel let go of this session.
    public func end(_ panel: QLPreviewPanel) {
        if panel.dataSource === self { panel.dataSource = nil }
        if panel.delegate === self { panel.delegate = nil }
        self.panel = nil
        items = []
    }

    /// Reads ``files`` again and shows the first; does nothing while no panel is controlled, or
    /// when the files are the ones shown already (the panel would restart a playing movie).
    public func reload() {
        guard let panel else { return }
        let now = files()
        guard now != items else { return }
        items = now
        panel.reloadData()
        panel.currentPreviewItemIndex = 0
    }

    // MARK: - QLPreviewPanelDataSource

    public func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { items.count }

    public func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        guard items.indices.contains(index) else { return nil }
        return items[index] as NSURL
    }

    // MARK: - QLPreviewPanelDelegate

    public func previewPanel(_ panel: QLPreviewPanel!, handle event: NSEvent!) -> Bool {
        guard let event, event.type == .keyDown else { return false }
        return onKey?(event) ?? false
    }

    public func previewPanel(_ panel: QLPreviewPanel!, sourceFrameOnScreenFor item: (any QLPreviewItem)!) -> NSRect {
        guard let url = (item as? NSURL) as URL?, let frame = sourceFrame?(url) else { return .zero }
        return frame
    }
}
