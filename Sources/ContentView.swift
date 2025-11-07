import SwiftUI
import AVKit
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var selectedVideoURL: URL?
    @State private var isPlaying = false
    @State private var showingFilePicker = false
    @StateObject private var wallpaperEngine = WallpaperEngine()
    @State private var scalingMode: VideoScalingMode = .aspectFit
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Text("LiveWallpaper")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding(.horizontal)
            
            // Video Preview Area
            Group {
                if let videoURL = selectedVideoURL {
                    VideoPlayerView(url: videoURL, isPlaying: $isPlaying)
                        .frame(width: 200, height: 200)
                        .background(Color.black)
                        .cornerRadius(12)
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 200, height: 200)
                        .overlay(
                            VStack {
                                Image(systemName: "video.slash")
                                    .font(.system(size: 40))
                                    .foregroundColor(.gray)
                                Text("No video selected")
                                    .foregroundColor(.gray)
                            }
                        )
                }
            }
            .padding(.horizontal)
            
            // Controls
            VStack(spacing: 15) {
                // File Selection
                HStack {
                    Button("Select Video") {
                        showingFilePicker = true
                    }
                    .buttonStyle(.borderedProminent)
                    
                    if selectedVideoURL != nil {
                        Button(isPlaying ? "Pause Preview" : "Play Preview") {
                            isPlaying.toggle()
                        }
                        .buttonStyle(.bordered)
                    }
                    
                    Spacer()
                }
                
                // Scaling Options
                HStack {
                    Text("Scaling Mode:")
                        .fontWeight(.medium)
                    
                    Picker("Scaling Mode", selection: $scalingMode) {
                        ForEach(VideoScalingMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                // Wallpaper Controls
                HStack {
                    Button(action: {
                        if wallpaperEngine.isActive {
                            // Stop wallpapers one by one
                            for screen in wallpaperEngine.screenWallpapers where screen.isActive {
                                wallpaperEngine.stopWallpaper(for: screen.id)
                            }
                        } else if let url = selectedVideoURL {
                            for screen in wallpaperEngine.screenWallpapers {
                                wallpaperEngine.setVideoWallpaper(for: screen.id, url: url, scalingMode: scalingMode)
                            }
                        }
                    }) {
                        Text(wallpaperEngine.isActive ? "Stop Wallpaper" : "Set as Wallpaper")
                    }
                    .buttonStyle(.bordered)
                    
                    Spacer()
                }
            }
            .padding(.horizontal)
            
            Spacer()
            
            // Status
            if let status = wallpaperEngine.status {
                HStack {
                    Circle()
                        .fill(wallpaperEngine.isActive ? Color.green : Color.gray)
                        .frame(width: 8, height: 8)
                    Text(status)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
        .frame(minWidth: 500, minHeight: 400)
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.movie, .video],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    // Validate file before setting
                    guard FileManager.default.fileExists(atPath: url.path) else {
                        print("Error: Selected file does not exist: \(url.path)")
                        return
                    }
                    
                    // Stop any existing preview playback before switching
                    isPlaying = false
                    selectedVideoURL = url
                }
            case .failure(let error):
                print("Error selecting file: \(error.localizedDescription)")
            }
        }
    }
}

struct VideoPlayerView: View {
    let url: URL
    @Binding var isPlaying: Bool
    @State private var player: AVPlayer?
    
    var body: some View {
        VideoPlayer(player: player)
            .onAppear {
                createPlayer()
            }
            .onChange(of: url) { _ in
                // URL changed - recreate player with new URL
                createPlayer()
            }
            .onChange(of: isPlaying) { newValue in
                if newValue {
                    player?.play()
                } else {
                    player?.pause()
                }
            }
            .onDisappear {
                cleanupPlayer()
            }
    }
    
    private func createPlayer() {
        // Clean up existing player first
        cleanupPlayer()
        
        // Create new player
        player = AVPlayer(url: url)
        // Disable audio to prevent microphone permission requests
        player?.isMuted = true
        player?.volume = 0.0
        
        if isPlaying {
            player?.play()
        }
    }
    
    private func cleanupPlayer() {
        player?.pause()
        player = nil
    }
}

enum VideoScalingMode: String, CaseIterable {
    case aspectFit = "aspectFit"
    case aspectFill = "aspectFill"
    case fill = "fill"
    
    var displayName: String {
        switch self {
        case .aspectFit: return "Fit"
        case .aspectFill: return "Fill"
        case .fill: return "Stretch"
        }
    }
}

// MARK: - Menu Bar Interface

struct MenuBarContentView: View {
    @ObservedObject var wallpaperEngine: WallpaperEngine
    @State private var showingFilePicker = false
    @State private var selectedScreenID: String?
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "video.fill")
                    .foregroundColor(.accentColor)
                Text("LiveWallpaper")
                    .font(.headline)
                    .fontWeight(.bold)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.borderless)
                .foregroundColor(.red)
            }
            .padding(.horizontal)
            .padding(.top)
            
            Divider()
                .padding(.vertical, 8)
            
            // Status
            if let status = wallpaperEngine.status {
                HStack {
                    Circle()
                        .fill(wallpaperEngine.isActive ? Color.green : Color.gray)
                        .frame(width: 8, height: 8)
                    Text(status)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            
            // Screen List
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(wallpaperEngine.screenWallpapers) { screenWallpaper in
                        ScreenWallpaperRow(
                            screenWallpaper: screenWallpaper,
                            wallpaperEngine: wallpaperEngine
                        )
                    }
                }
                .padding(.horizontal)
            }
            
            Divider()
                .padding(.vertical, 8)
            
            // Global Controls
            VStack(spacing: 8) {
                HStack {
                    Button("Stop All Wallpapers") {
                        wallpaperEngine.stopAllWallpapers()
                    }
                    .buttonStyle(.bordered)
                    .disabled(!wallpaperEngine.isActive)
                    
                    Spacer()
                }
                
                HStack {
                    Button("Browse Sample Videos") {
                        // Open wallpapers folder in Finder
                        if let appPath = Bundle.main.executableURL?.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent(),
                           let wallpapersURL = appPath.appendingPathComponent("wallpapers", isDirectory: true) as URL? {
                            NSWorkspace.shared.open(wallpapersURL)
                        }
                    }
                    .buttonStyle(.borderless)
                    .foregroundColor(.accentColor)
                    
                    Spacer()
                }
            }
            .padding(.horizontal)
            .padding(.bottom)
        }
        .frame(width: 400, height: 500)
    }
}

struct ScreenWallpaperRow: View {
    let screenWallpaper: ScreenWallpaper
    @ObservedObject var wallpaperEngine: WallpaperEngine
    @State private var showingFilePicker = false
    @State private var scalingMode: VideoScalingMode
    
    // Computed property to get live screen state from wallpaperEngine
    private var currentScreenState: ScreenWallpaper {
        wallpaperEngine.screenWallpapers.first { $0.id == screenWallpaper.id } ?? screenWallpaper
    }
    
    // Helper computed properties for cleaner logic
    private var isWallpaperActive: Bool {
        let active = currentScreenState.isActive
        print("DEBUG: isWallpaperActive for \(screenWallpaper.screenName): \(active)")
        return active
    }
    
    private var currentVideoURL: URL? {
        currentScreenState.videoURL
    }
    
    init(screenWallpaper: ScreenWallpaper, wallpaperEngine: WallpaperEngine) {
        self.screenWallpaper = screenWallpaper
        self.wallpaperEngine = wallpaperEngine
        self._scalingMode = State(initialValue: screenWallpaper.scalingMode)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Screen header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(currentScreenState.screenName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("\(Int(currentScreenState.screen.frame.width))×\(Int(currentScreenState.screen.frame.height))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Status indicator
                Circle()
                    .fill(isWallpaperActive ? Color.green : Color.gray)
                    .frame(width: 10, height: 10)
            }
            
            // Current video info
            if let videoURL = currentVideoURL {
                HStack {
                    Image(systemName: "video.fill")
                        .foregroundColor(.accentColor)
                        .frame(width: 16)
                    Text(videoURL.lastPathComponent)
                        .font(.caption)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                }
            } else {
                HStack {
                    Image(systemName: "video.slash")
                        .foregroundColor(.gray)
                        .frame(width: 16)
                    Text("No video selected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
            
            // Controls
            HStack(spacing: 8) {
                Button("Select Video") {
                    showingFilePicker = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                
                if currentVideoURL != nil {
                    if isWallpaperActive {
                        Button("Stop") {
                            print("DEBUG: Stopping wallpaper for screen: \(currentScreenState.screenName), isActive: \(isWallpaperActive)")
                            wallpaperEngine.stopWallpaper(for: screenWallpaper.id)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    } else {
                        Button("Start") {
                            print("DEBUG: Starting wallpaper for screen: \(currentScreenState.screenName), isActive: \(isWallpaperActive)")
                            if let videoURL = currentVideoURL {
                                wallpaperEngine.setVideoWallpaper(for: screenWallpaper.id, url: videoURL, scalingMode: scalingMode)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                }
                
                Spacer()
                
                // Scaling mode picker (compact)
                Picker("Scale", selection: $scalingMode) {
                    ForEach(VideoScalingMode.allCases, id: \.self) { mode in
                        Text(mode.displayName.prefix(3)).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 120)
                .controlSize(.small)
                .onChange(of: scalingMode) { newMode in
                    // Update the wallpaper engine's stored scaling mode
                    if let index = wallpaperEngine.screenWallpapers.firstIndex(where: { $0.id == screenWallpaper.id }) {
                        wallpaperEngine.screenWallpapers[index].scalingMode = newMode
                    }
                    // If wallpaper is active, restart it with new scaling mode
                    if isWallpaperActive, let videoURL = currentVideoURL {
                        wallpaperEngine.setVideoWallpaper(for: screenWallpaper.id, url: videoURL, scalingMode: newMode)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.movie, .video],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    // Validate file before setting
                    guard FileManager.default.fileExists(atPath: url.path) else {
                        print("Error: Selected file does not exist: \(url.path)")
                        return
                    }
                    wallpaperEngine.setVideoWallpaper(for: screenWallpaper.id, url: url, scalingMode: scalingMode)
                }
            case .failure(let error):
                print("Error selecting file for screen \(screenWallpaper.screenName): \(error.localizedDescription)")
            }
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
