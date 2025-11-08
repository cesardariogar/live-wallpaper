import Foundation

// Simple enum to represent the type of wallpaper file
public enum WallpaperType: String, Codable {
    case video
    case image
}

public struct WallpaperPreference: Codable {
    public let screenID: String
    private let _filePath: String // Stored property
    public let scalingMode: VideoScalingMode
    
    // Computed property to handle URLs
    public var filePath: URL {
        URL(fileURLWithPath: _filePath).standardized
    }
    
    public init(screenID: String, filePath: URL, scalingMode: VideoScalingMode) {
        self.screenID = screenID
        self._filePath = filePath.standardized.path
        self.scalingMode = scalingMode
    }
    
    // Custom Codable implementation to handle URL encoding
    private enum CodingKeys: String, CodingKey {
        case screenID
        case _filePath = "filePath"
        case scalingMode
    }
}

