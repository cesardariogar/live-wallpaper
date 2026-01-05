//
//  ContentTypes.swift
//  LiveWallpaper
//
//  Created by cesar garcia on 09/11/25.
//

import UniformTypeIdentifiers

enum ContentTypes {
    static let all: [UTType] = [
        // Video formats
        .movie,             // QuickTime (.mov)
        .video,             // generic video
        .mpeg,              // .mpg, .mpeg
        UTType.mpeg4Movie,               // .mp4
        UTType("com.apple.m4v-video")!,  // .m4v (custom)
        .avi,               // legacy
        .quickTimeMovie,    // explicit QuickTime type
        
        // Image formats
            .image,             // generic image
        .png,               // lossless
        .jpeg,              // common
        .gif,               // supports animation
        .tiff,              // high-quality
        .bmp,               // legacy
        .heic,              // Apple’s HEIF
        .heif               // HEIC variant
    ];
    
    static func isSupportedFile(_ url: URL) -> Bool {
        guard let type = try? url.resourceValues(forKeys: [.contentTypeKey]).contentType else { return false }
        return ContentTypes.all.contains(type)
    }
}

