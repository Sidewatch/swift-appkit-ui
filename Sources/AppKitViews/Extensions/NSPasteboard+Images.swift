//
//  NSPasteboard+Images.swift
//  AppKitViews
//
//  The images a drop or a paste carries, for a document that embeds them rather than names their paths.
//
//  Created by David Sherlock on 12/28/26.
//  Copyright © 2026 ArrayPress Limited. MIT licence.
//

import AppKit
import UniformTypeIdentifiers

/// The images a drop or a paste carries. The path-text flow a terminal wants is `readDroppedFiles`.
extension NSPasteboard {

    /// The types an image can arrive as, for a drop target's `acceptableDragTypes`.
    public static var imageTypes: [NSPasteboard.PasteboardType] {
        [.fileURL, .png, .tiff] + NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) }
    }

    /// Whether a drag carries images and nothing else: files that are ALL images (by `extensions`,
    /// lowercase), promised image files, or image bytes. A mixed drag answers false and is left to the
    /// target's ordinary drop.
    @MainActor public func holdsImagesToDrop(extensions: Set<String>) -> Bool {
        let files = droppedFiles
        if !files.isEmpty { return Self.areImages(files, extensions) }
        return !imagePromises(extensions).isEmpty || holdsImageBytes
    }

    /// Whether ⌘V should embed images: files that are all images, or image bytes with no text beside them.
    /// Finder writes a copied file's NAME as text, so text does not outrank a file; a word processor writes
    /// a picture of the text it copied, so text does outrank bytes.
    @MainActor public func holdsImagesToPaste(extensions: Set<String>) -> Bool {
        let files = droppedFiles
        if !files.isEmpty { return Self.areImages(files, extensions) }
        return string(forType: .string) == nil && holdsImageBytes
    }

    /// Hands over the images on the board, all in one call, or one call per promised file as it lands
    /// (later, on the main actor). Files win over promises, and promises over bytes: a browser offers the
    /// same picture as both, and the promised file keeps its name and format. False when there are none.
    @discardableResult
    @MainActor public func readImages(extensions: Set<String>, receive: @escaping @MainActor ([PasteboardImage]) -> Void) -> Bool {
        let files = droppedFiles
        if !files.isEmpty {
            guard Self.areImages(files, extensions) else { return false }
            receive(files.map(PasteboardImage.file))
            return true
        }
        let promises = imagePromises(extensions)
        if !promises.isEmpty { return Self.receivePromises(promises) { receive([.file($0)]) } }
        let images = imageBytes()
        guard !images.isEmpty else { return false }
        receive(images.map(PasteboardImage.png))
        return true
    }

    private var droppedFiles: [URL] {
        (readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
    }

    private var holdsImageBytes: Bool { availableType(from: [.png, .tiff]) != nil }

    /// The promised files, when every one of them says it is an image. A promise names its type as a
    /// uniform type, or as a bare extension.
    private func imagePromises(_ extensions: Set<String>) -> [NSFilePromiseReceiver] {
        let promises = (readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver]) ?? []
        let types = promises.flatMap(\.fileTypes)
        guard !types.isEmpty else { return [] }
        let areImages = types.allSatisfy { UTType($0)?.conforms(to: .image) == true || extensions.contains($0.lowercased()) }
        return areImages ? promises : []
    }

    private static func areImages(_ files: [URL], _ extensions: Set<String>) -> Bool {
        files.allSatisfy { extensions.contains($0.pathExtension.lowercased()) }
    }
}
