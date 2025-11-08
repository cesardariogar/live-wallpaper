import SwiftUI
import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarItem: NSStatusItem?
    private var popover: NSPopover?
    private var wallpaperEngine: WallpaperEngine!
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        wallpaperEngine = WallpaperEngine()
        
        #if DEBUG
        // Skip UI setup when running tests
        if isRunningTests {
            return
        }
        #endif
        
        // Always run as accessory app (menu bar only, hidden from dock)
        NSApp.setActivationPolicy(.accessory)
        
        setupStatusBarItem()
        setupPopover()
    }
    
    private func setupStatusBarItem() {
        statusBarItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusBarItem?.button {
            button.image = NSImage(systemSymbolName: "video.fill", accessibilityDescription: "LiveWallpaper")
            button.action = #selector(togglePopover)
            button.target = self
        }
    }
    
    private func setupPopover() {
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 400, height: 500)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(
            rootView: ContentView()
                .environmentObject(wallpaperEngine)
        )
    }
    
    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusBarItem?.button else { return }
        
        if let popover = popover {
            if popover.isShown {
                popover.performClose(sender)
            } else {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }
}