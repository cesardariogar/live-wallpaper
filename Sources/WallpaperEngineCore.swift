import Foundation

public class WallpaperEngineCore: ObservableObject {
    @Published public var status: String = "Ready"
    @Published public var isActive: Bool = false
    
    private let preferencesKey = "SavedWallpaperPreferences"
    
    public init() {
        #if !TEST
        self.status = "Ready"
        #else
        self.status = "Testing"
        #endif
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
        guard let data = UserDefaults.standard.data(forKey: preferencesKey),
              let preferences = try? JSONDecoder().decode([WallpaperPreference].self, from: data) else {
            return []
        }
        return preferences
    }
}