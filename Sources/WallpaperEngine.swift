import Foundation
import AppKit
import AVFoundation
import AVKit
import SwiftUI

// Data structure to hold screen-specific wallpaper info
struct ScreenWallpaper: Identifiable {
    let id: String // Screen identifier
    let screenName: String
    var screen: NSScreen  // Allow screen updates for configuration changes
    var videoURL: URL?
    var scalingMode: VideoScalingMode
    var isActive: Bool = false
}

class WallpaperEngine: ObservableObject {
    private var wallpaperWindows: [String: NSWindow] = [:] // Key: screen ID
    private var players: [String: AVPlayer] = [:] // Key: screen ID
    private var playerLayers: [String: AVPlayerLayer] = [:] // Key: screen ID
    private var playerObservers: [String: NSObjectProtocol] = [:] // Key: screen ID
    
    @Published var isActive: Bool = false
    @Published var status: String?
    @Published var screenWallpapers: [ScreenWallpaper] = []
    
    private let preferencesKey = "SavedWallpaperPreferences"
    
    init() {
        status = "Ready"
        updateScreenList()
        
        // Listen for screen configuration changes
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleScreenConfigurationChange()
        }
        
        // Restore saved wallpapers after a short delay to ensure screens are ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.restoreSavedWallpapers()
        }
    }
    
    deinit {
        stopAllWallpapers()
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Screen Management
    
    private func updateScreenList() {
        let currentScreens = NSScreen.screens
        var newScreenWallpapers: [ScreenWallpaper] = []
        
        for (index, screen) in currentScreens.enumerated() {
            let screenID = screenIdentifier(for: screen)
            let screenName = screenDisplayName(for: screen, index: index)
            
            // Try to find existing configuration for this screen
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
                    videoURL: nil,
                    scalingMode: .aspectFit,
                    isActive: false
                )
                newScreenWallpapers.append(newScreen)
            }
        }
        
        // Update on main thread to prevent UI crashes
        DispatchQueue.main.async { [weak self] in
            self?.screenWallpapers = newScreenWallpapers
            self?.updateStatus()
        }
    }
    
    private func screenIdentifier(for screen: NSScreen) -> String {
        // Use screen frame as identifier (not perfect but works for most cases)
        return "\(screen.frame.origin.x)_\(screen.frame.origin.y)_\(screen.frame.size.width)_\(screen.frame.size.height)"
    }
    
    private func screenDisplayName(for screen: NSScreen, index: Int) -> String {
        if screen == NSScreen.main {
            return "Main Display"
        } else {
            return "Display \(index + 1)"
        }
    }
    
    private func handleScreenConfigurationChange() {
        // Stop wallpapers on screens that no longer exist
        let currentScreenIDs = Set(NSScreen.screens.map { screenIdentifier(for: $0) })
        let activeScreenIDs = Set(screenWallpapers.map { $0.id })
        let removedScreenIDs = activeScreenIDs.subtracting(currentScreenIDs)
        
        for screenID in removedScreenIDs {
            stopWallpaper(for: screenID)
        }
        
        // Update screen list
        updateScreenList()
        
        // Restart active wallpapers on existing screens
        for screenWallpaper in screenWallpapers where screenWallpaper.isActive {
            if let videoURL = screenWallpaper.videoURL {
                startWallpaper(for: screenWallpaper.id, videoURL: videoURL, scalingMode: screenWallpaper.scalingMode)
            }
        }
    }
    
    // MARK: - Public Interface
    
    func setVideoWallpaper(for screenID: String, url: URL, scalingMode: VideoScalingMode) {
        print("DEBUG: setVideoWallpaper called for screenID: \(screenID), url: \(url.lastPathComponent)")
        
        // Update the screen configuration immediately
        if let index = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
            screenWallpapers[index].videoURL = url
            screenWallpapers[index].scalingMode = scalingMode
        }
        
        // Start the wallpaper
        startWallpaper(for: screenID, videoURL: url, scalingMode: scalingMode)
        updateStatus()
        
        // Save preferences after successful setup
        saveWallpaperPreferences()
    }
    
    func stopWallpaper(for screenID: String) {
        print("DEBUG: stopWallpaper called for screenID: \(screenID)")
        
        // Update state first
        if let index = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
            screenWallpapers[index].isActive = false
        }
        
        // Stop and cleanup player
        if let player = players[screenID] {
            player.pause()
            players.removeValue(forKey: screenID)
        }
        
        // Remove notification observer
        if let observer = playerObservers[screenID] {
            NotificationCenter.default.removeObserver(observer)
            playerObservers.removeValue(forKey: screenID)
        }
        
        // Remove player layer
        if let playerLayer = playerLayers[screenID] {
            playerLayer.removeFromSuperlayer()
            playerLayers.removeValue(forKey: screenID)
        }
        
        // Handle window cleanup
        if let window = wallpaperWindows[screenID] {
            window.orderOut(nil)
            window.close()
            wallpaperWindows.removeValue(forKey: screenID)
        }
        
        // Update status
        updateStatus()
    }
    
    func stopAllWallpapers() {
        // Get all active screen IDs from screenWallpapers
        let activeScreenIDs = screenWallpapers.filter { $0.isActive }.map { $0.id }
        
        // Stop each active wallpaper
        for screenID in activeScreenIDs {
            stopWallpaper(for: screenID)
        }
        
        // Clear saved preferences when stopping all
        clearSavedPreferences()
        
        // Update status
        updateStatus()
    }
    
    private func saveWallpaperPreferences() {
        let preferences = screenWallpapers.compactMap { screen -> WallpaperPreference? in
            guard let videoURL = screen.videoURL else { return nil }
            return WallpaperPreference(
                screenID: screen.id,
                videoPath: videoURL.path,
                scalingMode: screen.scalingMode
            )
        }
        
        if let encoded = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(encoded, forKey: preferencesKey)
        }
    }
    
    private func clearSavedPreferences() {
        UserDefaults.standard.removeObject(forKey: preferencesKey)
    }
    
    private func restoreSavedWallpapers() {
        guard let data = UserDefaults.standard.data(forKey: preferencesKey),
              let preferences = try? JSONDecoder().decode([WallpaperPreference].self, from: data) else {
            return
        }
        
        for preference in preferences {
            let url = URL(fileURLWithPath: preference.videoPath)
            if FileManager.default.fileExists(atPath: url.path) {
                setVideoWallpaper(
                    for: preference.screenID,
                    url: url,
                    scalingMode: preference.scalingMode
                )
            }
        }
    }
    
    // Legacy method for backward compatibility
    func setVideoWallpaper(url: URL, scalingMode: VideoScalingMode) {
        // Apply the same video to all screens
        for screenWallpaper in screenWallpapers {
            setVideoWallpaper(for: screenWallpaper.id, url: url, scalingMode: scalingMode)
        }
    }
    
    // Legacy method for backward compatibility
    func stopWallpaper() {
        stopAllWallpapers()
    }
    
    // MARK: - Private Methods
    
    private func startWallpaper(for screenID: String, videoURL: URL, scalingMode: VideoScalingMode) {
        print("DEBUG: startWallpaper called for screenID: \(screenID), url: \(videoURL.lastPathComponent)")
        
        // Find the screen
        guard let screenWallpaper = screenWallpapers.first(where: { $0.id == screenID }) else {
            print("ERROR: Screen not found for ID: \(screenID)")
            return
        }
        
        // Validate video file exists and is readable
        guard FileManager.default.fileExists(atPath: videoURL.path) else {
            print("ERROR: Video file does not exist: \(videoURL.path)")
            return
        }
        
        let screen = screenWallpaper.screen
        let screenFrame = screen.frame
        
        // Stop existing wallpaper for this screen first
        stopWallpaper(for: screenID)
        
        // For multi-monitor setups, we need to create the window with the correct screen bounds
        // Create window with exact screen frame for proper positioning
        let window = NSWindow(
            contentRect: screenFrame,
            styleMask: [],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        
        // Configure window to be behind everything else
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 1)
        window.backgroundColor = .black
        window.ignoresMouseEvents = true
        window.isOpaque = true
        window.hasShadow = false
        window.alphaValue = 1.0
        window.isMovable = false
        window.styleMask = [] // Ensure no window decorations
        window.isReleasedWhenClosed = false
        window.contentView?.wantsLayer = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .managed]
        
        // Critical: Set the frame to exactly match the screen bounds AFTER window creation
        // This ensures proper positioning on secondary monitors
        window.setFrame(screenFrame, display: false)
        
        // Force the window to appear on the correct screen
        if let screenNumber = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
            // Additional verification that we're on the right screen
            print("Setting wallpaper on screen: \(screenNumber)")
        }
        
        // Create the content view that fills the entire screen
        let contentView = NSView(frame: NSRect(origin: .zero, size: screenFrame.size))
        contentView.wantsLayer = true
        contentView.autoresizingMask = [.width, .height]
        window.contentView = contentView
        
        // Create and configure AVPlayer
        let player = AVPlayer(url: videoURL)
        player.isMuted = true
        player.volume = 0.0
        
        // Create player layer
        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.frame = contentView.bounds
        playerLayer.videoGravity = scalingMode.avLayerVideoGravity
        
        // Add player layer to content view
        contentView.layer?.addSublayer(playerLayer)
        
        // Configure looping
        player.actionAtItemEnd = .none
        let observer = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { _ in
            player.seek(to: .zero)
            player.play()
        }
        
        // Store the observer
        playerObservers[screenID] = observer
        
        // Store references
        wallpaperWindows[screenID] = window
        players[screenID] = player
        playerLayers[screenID] = playerLayer
        
        // Update screen configuration
        if let index = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
            screenWallpapers[index].isActive = true
        }
        
        // Show window and start playback
        window.makeKeyAndOrderFront(nil)
        window.orderBack(nil)
        player.play()
        
        // Update status
        updateStatus()
        
        // Update screen configuration
        if let index = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
            screenWallpapers[index].isActive = true
        }
    }
    
    private func updateStatus() {
        let activeCount = screenWallpapers.filter { $0.isActive }.count
        let totalCount = screenWallpapers.count
        
        if activeCount == 0 {
            status = "Ready - \(totalCount) display(s) detected"
            isActive = false
        } else {
            status = "Active on \(activeCount) of \(totalCount) display(s)"
            isActive = true
        }
    }
}

extension VideoScalingMode {
    var avLayerVideoGravity: AVLayerVideoGravity {
        switch self {
        case .aspectFit:
            return .resizeAspect
        case .aspectFill:
            return .resizeAspectFill
        case .fill:
            return .resize
        }
    }
}
