import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let store = ConfigStore.shared

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "terminal.fill",
                                   accessibilityDescription: "Mejic")
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        let contentView = ContentView().environmentObject(store)
        popover = NSPopover()
        popover.contentSize = NSSize(width: 700, height: 460)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: contentView)

        store.installDefaultConfigIfNeeded()
    }

    @objc private func togglePopover(_ sender: AnyObject) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
