import Foundation
import AppKit
import AVFoundation
import AVKit
import SwiftUI

// Data structure to hold screen-specific wallpaper info
public struct ScreenWallpaper: Identifiable {
    public let id: String // Screen identifier
    public let screenName: String
    public var screen: NSScreen  // Allow screen updates for configuration changes
    public var wallpaperURL: URL?
    public var scalingMode: VideoScalingMode
    public var isActive: Bool = false
    
    public init(id: String, screenName: String, screen: NSScreen, wallpaperURL: URL? = nil, scalingMode: VideoScalingMode = .aspectFit, isActive: Bool = false) {
        self.id = id
        self.screenName = screenName
        self.screen = screen
        self.wallpaperURL = wallpaperURL
        self.scalingMode = scalingMode
        self.isActive = isActive
    }
}

public class WallpaperEngine: ObservableObject, WallpaperEngineProtocol {
    private var wallpaperWindows: [String: NSWindow] = [:] // Key: screen ID
    private var players: [String: AVPlayer] = [:] // Key: screen ID
    private var playerLayers: [String: AVPlayerLayer] = [:] // Key: screen ID
    private var playerObservers: [String: NSObjectProtocol] = [:] // Key: screen ID
    private var loopObservers: [String: NSObjectProtocol] = [:] // Key: screen ID
    private var imageViews: [String: NSImageView] = [:] // Key: screen ID
    
    @Published public var isActive: Bool = false
    @Published public var status: String = "Ready"
    @Published public var screenWallpapers: [ScreenWallpaper] = []
    
    private let preferencesKey = "SavedWallpaperPreferences"
    
    public init() {
        status = "Ready"
        
        #if !TEST
        setupUI()
        // Restore saved wallpapers after a short delay to ensure screens are ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.restoreSavedWallpapers()
        }
        
        // Register for screen change notifications
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenParameterChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        #endif
    }
    
    private func cleanup() {
        stopAllWallpapers()
        clearResources()
    }
    
    private func clearResources() {
        // Stop and clean up players
        for (_, player) in players {
            player.pause()
            player.replaceCurrentItem(with: nil)
        }
        players.removeAll()
        
        // Remove player layers
        for (_, layer) in playerLayers {
            layer.removeFromSuperlayer()
        }
        playerLayers.removeAll()
        
        // Remove observers
        for (_, observer) in playerObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        playerObservers.removeAll()
        
        // Remove loop observers
        for (_, observer) in loopObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        loopObservers.removeAll()
        
        // Remove image views
        for (_, imageView) in imageViews {
            imageView.removeFromSuperview()
        }
        imageViews.removeAll()
        
        // Close windows
        for (_, window) in wallpaperWindows {
            window.close()
        }
        wallpaperWindows.removeAll()
        
        // Update status
        DispatchQueue.main.async { [weak self] in
            self?.isActive = false
            self?.updateStatus()
        }
    }
    
    @objc private func handleScreenParameterChange() {
        // Handle screen resolution or arrangement changes
        DispatchQueue.main.async { [weak self] in
            self?.handleScreenConfigurationChange()
        }
    }
    
    public func savePreference(_ pref: WallpaperPreference) {
        var preferences = getSavedPreferences()
        if let index = preferences.firstIndex(where: { $0.screenID == pref.screenID }) {
            preferences[index] = pref
        } else {
            preferences.append(pref)
        }
        
        if let encoded = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(encoded, forKey: preferencesKey)
        }
    }
    
    public func getSavedPreferences() -> [WallpaperPreference] {
        if let data = UserDefaults.standard.data(forKey: preferencesKey),
           let preferences = try? JSONDecoder().decode([WallpaperPreference].self, from: data) {
            return preferences
        }
        return []
    }
    
    deinit {
        stopAllWallpapers()
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Screen Management
    
    internal func updateScreenList() {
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
    
    internal func handleScreenConfigurationChange() {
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
            if let url = screenWallpaper.wallpaperURL {
                startWallpaper(for: screenWallpaper.id, url: url, scalingMode: screenWallpaper.scalingMode)
            }
        }
    }
    
    // MARK: - Public Interface
    
    /// Generic API: set a wallpaper (image or video) for a given screen.
    public func setWallpaper(for screenID: String, url: URL, scalingMode: VideoScalingMode) {
        print("DEBUG: setWallpaper called for screenID: \(screenID), url: \(url.lastPathComponent)")

        // Determine file type using UTType-aware detector
        let type = FileTypeDetector.determineFileType(url: url)

        // Update configuration
        if let index = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
            screenWallpapers[index].wallpaperURL = url
            screenWallpapers[index].scalingMode = scalingMode
        }

        // Dispatch to specific starter
        switch type {
        case .video:
            startWallpaper(for: screenID, url: url, scalingMode: scalingMode)
        case .image:
            startImageWallpaper(for: screenID, url: url, scalingMode: scalingMode)
        }

        updateStatus()
        saveWallpaperPreferences()
    }
    
    public func stopWallpaper(for screenID: String) {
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
    
    public func stopAllWallpapers() {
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
            guard let wallpaperURL = screen.wallpaperURL else { return nil }
            return WallpaperPreference(
                screenID: screen.id,
                filePath: wallpaperURL.standardized,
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
    
    internal func restoreSavedWallpapers() {
        guard let data = UserDefaults.standard.data(forKey: preferencesKey),
              let preferences = try? JSONDecoder().decode([WallpaperPreference].self, from: data) else {
            return
        }
        
        for preference in preferences {
            let fileURL = preference.filePath
            if FileManager.default.fileExists(atPath: fileURL.path) {
                // Use generic setter so images/videos are restored correctly
                setWallpaper(for: preference.screenID, url: fileURL, scalingMode: preference.scalingMode)
            }
        }
    }
    
    // Legacy method for backward compatibility
    public func setWallpaper(url: URL, scalingMode: VideoScalingMode) {
        // Apply the same video to all screens
        for screenWallpaper in screenWallpapers {
            setWallpaper(for: screenWallpaper.id, url: url, scalingMode: scalingMode)
        }
    }
    
    // Legacy method for backward compatibility
    func stopWallpaper() {
        stopAllWallpapers()
    }
    
    // MARK: - Private Methods
    
    private func startWallpaper(for screenID: String, url: URL, scalingMode: VideoScalingMode) {
        print("DEBUG: startWallpaper called for screenID: \(screenID), url: \(url.lastPathComponent)")
        
        // Find the screen
        guard let screenWallpaper = screenWallpapers.first(where: { $0.id == screenID }) else {
            print("ERROR: Screen not found for ID: \(screenID)")
            return
        }
        
        // Validate file exists and is readable
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("ERROR: File does not exist: \(url.path)")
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
        let player = AVPlayer(url: url)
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
    }

    private func startImageWallpaper(for screenID: String, url: URL, scalingMode: VideoScalingMode) {
        print("DEBUG: startImageWallpaper called for screenID: \(screenID), url: \(url.lastPathComponent)")

        // Find the screen
        guard let screenWallpaper = screenWallpapers.first(where: { $0.id == screenID }) else {
            print("ERROR: Screen not found for ID: \(screenID)")
            return
        }

        // Validate file exists and is readable
        guard FileManager.default.fileExists(atPath: url.path), let image = NSImage(contentsOf: url) else {
            print("ERROR: Invalid image file: \(url.path)")
            return
        }

        let screen = screenWallpaper.screen
        let screenFrame = screen.frame

        // Stop existing wallpaper for this screen first
        stopWallpaper(for: screenID)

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
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .managed]

        // Ensure frame matches screen bounds
        window.setFrame(screenFrame, display: false)

        // Create image view with proper scaling
        let imageView = NSImageView(frame: NSRect(origin: .zero, size: screenFrame.size))
        imageView.image = image

        switch scalingMode {
        case .aspectFit:
            imageView.imageScaling = .scaleProportionallyUpOrDown
        case .aspectFill:
            imageView.imageScaling = .scaleProportionallyUpOrDown
            imageView.imageAlignment = .alignCenter
        case .fill:
            imageView.imageScaling = .scaleAxesIndependently
        }

        window.contentView = imageView
        window.makeKeyAndOrderFront(nil)
        window.orderBack(nil)

        // Store reference
        wallpaperWindows[screenID] = window

        // Update screen configuration
        if let index = screenWallpapers.firstIndex(where: { $0.id == screenID }) {
            screenWallpapers[index].isActive = true
        }

        updateStatus()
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
