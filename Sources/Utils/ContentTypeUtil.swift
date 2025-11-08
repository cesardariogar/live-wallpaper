import Foundation
import UniformTypeIdentifiers

public enum ContentTypeUtil {
    public static var supportedContentTypes: [UTType] {
        // Video types
        let videoTypes: [UTType] = [.movie, .video, .mpeg, .mpeg2Video, .mpeg4Movie, .quickTimeMovie]
        
        // Image types
        let imageTypes: [UTType] = [.image, .jpeg, .png, .heic, .tiff, .gif, .webP]
        
        return videoTypes + imageTypes
    }
    
    public static func isSupported(url: URL) -> Bool {
        if let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType {
            return supportedContentTypes.contains { type.conforms(to: $0) }
        }
        return false
    }
}