import Foundation

public protocol WallpaperEngineProtocol {
    var status: String { get }
    var isActive: Bool { get }
    var screenWallpapers: [ScreenWallpaper] { get }
    
    func savePreference(_ pref: WallpaperPreference)
    func getSavedPreferences() -> [WallpaperPreference]
    func setWallpaper(for screenID: String, url: URL, scalingMode: VideoScalingMode)
    func setWallpaper(url: URL, scalingMode: VideoScalingMode)
    func stopWallpaper(for screenID: String)
    func stopAllWallpapers()
}

#if TEST
public class WallpaperEngineStub: WallpaperEngineProtocol {
    public var status: String = "Testing"
    public var isActive: Bool = false
    public var screenWallpapers: [ScreenWallpaper] = []
    private var preferences: [WallpaperPreference] = []
    
    public init() {}
    
    public func savePreference(_ pref: WallpaperPreference) {
        if let index = preferences.firstIndex(where: { $0.screenID == pref.screenID }) {
            preferences[index] = pref
        } else {
            preferences.append(pref)
        }
    }
    
    public func getSavedPreferences() -> [WallpaperPreference] {
        return preferences
    }
    
    public func setWallpaper(for screenID: String, url: URL, scalingMode: VideoScalingMode) {
        // Stub implementation
        isActive = true
    }
    
    public func setWallpaper(url: URL, scalingMode: VideoScalingMode) {
        // Stub implementation
        isActive = true
    }
    
    public func stopWallpaper(for screenID: String) {
        // Stub implementation
        isActive = false
    }
    
    public func stopAllWallpapers() {
        // Stub implementation
        isActive = false
    }
}

typealias WallpaperEngineImpl = WallpaperEngineStub
#else
typealias WallpaperEngineImpl = WallpaperEngine
#endif