# WARP.md

This file provides guidance to WARP (warp.dev) when working with code in this repository.

## Project Overview

LiveWallpaper is a macOS menu bar application that allows users to set videos or images as animated desktop wallpapers on multiple displays. The app runs as an accessory application (menu bar only, hidden from dock) and supports per-display wallpaper configuration with different scaling modes.

**Minimum Requirements:** macOS 13.0+, Swift 5.9+

## Common Commands

### Building
```bash
# Build using Swift Package Manager (recommended)
swift build

# Build debug configuration
swift build -c debug

# Build release configuration  
swift build -c release

# Build app bundle using shell script
./build.sh
```

### Running
```bash
# Run directly with SPM
swift run

# Run from built app bundle
open build/LiveWallpaper.app

# Or execute the binary directly
./build/LiveWallpaper
```

### Testing
```bash
# Run all tests
swift test

# Run tests with verbose output
swift test --verbose

# Run specific test
swift test --filter LiveWallpaperTests.testEngineInitialState
```

### Debugging
- Use VS Code with Swift extension (launch configurations in `.vscode/launch.json`)
- Debug and Release configurations available
- Tests should run on the main thread due to AppKit dependencies

## Architecture

### Core Components

**WallpaperEngine** (`WallpaperEngine.swift`)
- Main engine that manages wallpaper state across multiple displays
- Handles video playback via AVPlayer and AVPlayerLayer
- Handles static image display via NSImageView
- Creates borderless NSWindows positioned behind all other windows at desktop level
- Manages per-screen wallpaper configuration and lifecycle
- Persists preferences to UserDefaults as JSON
- Responds to screen configuration changes (added/removed/repositioned displays)

**WallpaperEngineProtocol** (`WallpaperEngineProtocol.swift`)
- Defines the interface for wallpaper engine implementations
- Includes `WallpaperEngineStub` for testing (activated via `TEST` compiler flag)
- Protocol allows dependency injection in tests without AppKit

**UI Layer**
- `AppDelegate.swift`: Sets up menu bar item and popover interface
- `ContentView.swift`: SwiftUI views for menu bar popover interface
- `MenuBarContentView`: Per-screen wallpaper controls with file pickers
- `ScreenWallpaperRow`: Individual screen configuration UI
- App runs as `.accessory` policy (menu bar only, no dock icon)

**Content Type Detection**
- `FileTypeDetector.swift`: Determines if file is image or video using UTType
- `ContentTypeUtil.swift`: Provides supported UTType list for file picker
- Supports videos (mp4, mov, m4v, mkv, avi, wmv) and images (jpg, png, heic, gif, webp, tiff, bmp)

### Key Data Structures

**ScreenWallpaper** (`WallpaperEngine.swift`)
- Represents wallpaper configuration for a single display
- Contains screen reference, URL, scaling mode, and active state
- Screen ID is derived from frame coordinates (not perfect but works for most cases)

**WallpaperPreference** (`WallpaperPreferences.swift`)
- Codable struct for persisting wallpaper settings
- Stores screen ID, file path as string, and scaling mode
- Automatically restored on app launch

**VideoScalingMode** (`VideoScalingMode.swift`)
- Three modes: `aspectFit` (letterbox), `aspectFill` (crop to fill), `fill` (stretch)
- Maps to AVLayerVideoGravity for videos
- Maps to NSImageView scaling modes for images

### Window Management Strategy

Wallpapers are implemented as borderless NSWindows:
- Window level set below desktop: `CGWindowLevelForKey(.desktopWindow) - 1`
- Windows positioned exactly at screen frame coordinates
- Collection behavior: `.canJoinAllSpaces`, `.stationary`, `.ignoresCycle`, `.managed`
- Mouse events ignored so windows don't interfere with desktop interaction
- Separate windows created per display for multi-monitor support

### Testing Architecture

- Tests use protocol-based dependency injection via `WallpaperEngineProtocol`
- `TEST` compiler flag switches between real `WallpaperEngine` and `WallpaperEngineStub`
- Tests validate preferences persistence, file type detection, and Codable conformance
- Screen management tests use mock `ScreenWallpaper` objects
- All tests must run on main thread due to AppKit requirements

## Development Guidelines

### Adding Support for New File Types

1. Add UTType to `ContentTypeUtil.supportedContentTypes`
2. Update `FileTypeDetector.determineFileType()` if needed
3. Ensure `WallpaperEngine.setWallpaper()` routes correctly based on type

### Modifying Screen Management

- Screen identification uses frame coordinates (see `screenIdentifier(for:)`)
- Always update on main thread to prevent UI crashes
- Handle screen configuration changes in `handleScreenConfigurationChange()`
- Stop wallpapers for removed screens before updating screen list

### Persistence

- Preferences saved to UserDefaults under key `SavedWallpaperPreferences`
- File paths stored as strings and converted to URLs on read
- Preferences automatically restored 1 second after app launch
- Clear preferences when stopping all wallpapers

### Compiler Flags

- `TEST`: Activates test stubs and skips UI initialization
- `DEBUG`: Used in AppDelegate to detect test environment

### Window Positioning

When creating wallpaper windows:
1. Create window with screen frame
2. Set window level below desktop
3. Call `setFrame(screenFrame, display: false)` after creation
4. Verify screen assignment via device description
5. Content view must have `wantsLayer = true` for video playback

## Known Patterns

- Use `DispatchQueue.main.async` for UI updates in engine callbacks
- Video players must be muted (`isMuted = true`, `volume = 0.0`) to avoid microphone permission requests
- Loop videos by observing `AVPlayerItemDidPlayToEndTime` and seeking to zero
- Always clean up observers in `deinit` or when stopping wallpapers
- File paths should be standardized via `URL.standardized` before storage
