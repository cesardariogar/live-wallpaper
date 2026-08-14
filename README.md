# LiveWallpaper (a.k.a. my first vibe coded app, use it at your own risk)

A macOS menu bar application that lets you set videos or images as animated desktop wallpapers across multiple displays.

![macOS](https://img.shields.io/badge/macOS-13.0+-blue)
![Swift](https://img.shields.io/badge/Swift-5.9+-orange)

## Features

- 🎥 **Video Wallpapers**: Set MP4, MOV, and other video formats as live desktop backgrounds
- 🖼️ **Image Wallpapers**: Support for JPEG, PNG, HEIC, GIF, WebP, TIFF, and BMP
- 🖥️ **Multi-Display Support**: Configure different wallpapers for each connected display
- 📐 **Scaling Modes**: Choose between Fit (letterbox), Fill (crop to fill), or Stretch
- 💾 **Persistence**: Automatically restores your wallpaper settings on app launch
- 🎯 **Menu Bar Interface**: Lightweight app that lives in your menu bar, hidden from dock

## Requirements

- macOS 13.0 (Ventura) or later
- Swift 5.9 or later

## Building

### Using Swift Package Manager (Recommended)

```bash
# Build the project
swift build

# Run directly
swift run
```

### Using the Build Script

```bash
# Build app bundle
./build.sh

# Launch the app
open build/LiveWallpaper.app
```

The build script creates a standalone `.app` bundle at `build/LiveWallpaper.app` with proper Info.plist and icon resources.

## Usage

1. Launch the app - it will appear in your menu bar with a video icon
2. Click the menu bar icon to open the control panel
3. For each display:
   - Click "Select Video" to choose a video or image file
   - Choose your preferred scaling mode (Fit/Fill/Stretch)
   - Click "Start" to activate the wallpaper
4. Your settings are automatically saved and restored on next launch

## Development

### Running Tests

```bash
# Run all tests
swift test

# Run tests with verbose output
swift test --verbose

# Run a specific test
swift test --filter LiveWallpaperTests.testEngineInitialState
```

### Project Structure

- `Sources/WallpaperEngine.swift` - Core engine managing wallpaper state and playback
- `Sources/AppDelegate.swift` - Menu bar app setup
- `Sources/ContentView.swift` - SwiftUI interface components
- `Sources/Utils/` - File type detection and content utilities
- `Tests/` - Unit tests with protocol-based dependency injection

See [WARP.md](WARP.md) for detailed architecture documentation.

## About

This project was vibe-coded as an exercise using [Warp](https://warp.dev) and GitHub Copilot to explore rapid prototyping of native macOS applications with Swift and SwiftUI.

## License

See [LICENSE](LICENSE) file for details.
