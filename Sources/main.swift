import SwiftUI
import AppKit

@main
struct LiveWallpaperApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarItem: NSStatusItem?
    private var popover: NSPopover?
    private var wallpaperEngine = WallpaperEngine()
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Always run as accessory app (menu bar only, hidden from dock)
        NSApp.setActivationPolicy(.accessory)
        
        // Create status bar item
        setupStatusBarItem()
        
        // Create popover
        setupPopover()
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool {
        return false // Keep app running even when window is closed
    }
    
    private func setupStatusBarItem() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let statusButton = statusBarItem?.button {
            statusButton.image = NSImage(systemSymbolName: "video.fill", accessibilityDescription: "LiveWallpaper")
            statusButton.action = #selector(statusBarButtonClicked)
            statusButton.target = self
        }
    }
    
    private func setupPopover() {
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 400, height: 500)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: MenuBarContentView(wallpaperEngine: wallpaperEngine))
    }
    
    @objc private func statusBarButtonClicked() {
        guard let statusButton = statusBarItem?.button,
              let popover = popover else { return }
        
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: statusButton.bounds, of: statusButton, preferredEdge: .minY)
        }
    }
}
