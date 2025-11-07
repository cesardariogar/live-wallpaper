import Foundation

struct WallpaperPreference: Codable {
    let screenID: String
    let videoPath: String
    let scalingMode: VideoScalingMode
    
    init(screenID: String, videoPath: String, scalingMode: VideoScalingMode) {
        self.screenID = screenID
        self.videoPath = videoPath
        self.scalingMode = scalingMode
    }
}

// Make VideoScalingMode codable so it can be saved
extension VideoScalingMode: Codable { }