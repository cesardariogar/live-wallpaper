import Foundation
import AppKit
import AVFoundation
import AVKit

#if !TEST
extension WallpaperEngine {
    internal func setupUI() {
        internalUpdateScreenList()
        
        // Listen for screen configuration changes
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleScreenConfigurationChange()
        }
        
        // Restore saved preferences
        restoreSavedWallpapers()
    }
    
    fileprivate func internalUpdateScreenList() {
        var newScreenWallpapers: [ScreenWallpaper] = []
        
        for screen in NSScreen.screens {
            let screenID = String(describing: screen)
            let screenName = "Display \(newScreenWallpapers.count + 1)"
            
            // Check if we already have configuration for this screen
            if let existingIndex = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
                // Update the screen reference but preserve other settings
                var existing = screenWallpapers[existingIndex]
                existing.screen = screen  // Update screen reference
                newScreenWallpapers.append(existing)
            } else {
                // Create new screen configuration
                let newScreen = ScreenWallpaper(
                    id: screenID,
                    screenName: screenName,
                    screen: screen,
                    wallpaperURL: nil,
                    scalingMode: .aspectFit,
                    isActive: false
                )
                newScreenWallpapers.append(newScreen)
            }
        }
        
        // Update on main thread to prevent UI crashes
        DispatchQueue.main.async { [weak self] in
            self?.screenWallpapers = newScreenWallpapers
        }
    }
}
#endif