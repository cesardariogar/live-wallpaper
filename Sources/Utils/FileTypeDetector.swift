import Foundation
import UniformTypeIdentifiers

// Public helper to determine whether a file URL is an image or a video.
// Uses UTType where possible, falling back to extension checks.
public enum FileTypeDetector {
    public static func determineFileType(url: URL) -> WallpaperType {
        // Try UTType first
        if let utt = UTType(filenameExtension: url.pathExtension) {
            if utt.conforms(to: .image) {
                return .image
            }
            if utt.conforms(to: .audiovisualContent) || utt.conforms(to: .movie) {
                return .video
            }
        }

        // Fallback: use extension lists similar to previous implementation
        let imageExtensions = ["jpg", "jpeg", "png", "heic", "tiff", "bmp", "gif", "webp", "svg"]
        let fileExtension = url.pathExtension.lowercased()
        if imageExtensions.contains(fileExtension) {
            return .image
        }

        // Default to video when in doubt
        return .video
    }
}
