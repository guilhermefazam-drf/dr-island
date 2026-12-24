import AppKit
import DrIslandCore
import SwiftUI

/// Development aid: `DR_ISLAND_SETTINGS_SNAPSHOT=<folder>` writes a picture of every settings page, drawn by the app
/// itself (no screen recording). Use it with `DR_ISLAND_DEMO=1`, so no real work is in the pictures.
@MainActor
enum SettingsSnapshot {
    static let folder = ProcessInfo.processInfo.environment["DR_ISLAND_SETTINGS_SNAPSHOT"].map { URL(fileURLWithPath: $0) }

    static func write(to folder: URL, view: @escaping () -> SettingsView) async {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for page in SettingsPage.allCases {
            UserDefaults.standard.set(page.rawValue, forKey: SettingsPage.pendingKey)  // read when the view is created
            // Borderless, so it can be taller than the screen and show the page without scrolling.
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 780, height: 1700), styleMask: [.borderless], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view())
            window.orderBack(nil)
            try? await Task.sleep(for: .seconds(0.8))
            if let content = window.contentView, let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) {
                content.cacheDisplay(in: content.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent("\(page.rawValue).png"))
            }
            window.close()
        }
        FileHandle.standardError.write(Data("settings snapshots written\n".utf8))
    }
}
