import XCTest
@testable import LiveWallpaper

typealias WallpaperEngineImpl = WallpaperEngine
import Foundation

final class LiveWallpaperTests: XCTestCase {
    var engine: WallpaperEngineProtocol!
    
    override class func setUp() {
        super.setUp()
        print("Starting test suite setup")
        // Ensure we're running on the main thread for AppKit-related tests
        if !Thread.isMainThread {
            print("WARNING: Tests not running on main thread!")
        }
    }
    
    override func setUp() {
        super.setUp()
        print("Setting up test case")
        engine = WallpaperEngine()
    }
    
    override func tearDown() {
        print("Tearing down test case")
        engine = nil
        super.tearDown()
    }
    
    override class func tearDown() {
        print("Finishing test suite")
        super.tearDown()
    }
    
    func testEngineInitialState() {
        XCTAssertEqual(engine.status, "Ready")
        XCTAssertFalse(engine.isActive)
        // In test environment, screen list might be empty since we're not in a GUI context
        XCTAssertNotNil(engine.screenWallpapers, "Screen list should be initialized")
    }
    
    func testSavingAndLoadingPreferences() {
        let testPref = WallpaperPreference(
            screenID: "test-screen-1",
            filePath: URL(fileURLWithPath: "/path/to/wallpaper.mp4"),
            scalingMode: .aspectFit
        )
        
        engine.savePreference(testPref)
        let savedPrefs = engine.getSavedPreferences()
        
        XCTAssertEqual(savedPrefs.count, 1)
        XCTAssertEqual(savedPrefs[0].screenID, "test-screen-1")
        XCTAssertEqual(savedPrefs[0].filePath, URL(fileURLWithPath: "/path/to/wallpaper.mp4"))
        XCTAssertEqual(savedPrefs[0].scalingMode, .aspectFit)
    }
    
    func testUpdatingExistingPreference() {
        let originalPref = WallpaperPreference(
            screenID: "test-screen-1",
            filePath: URL(fileURLWithPath: "/path/to/wallpaper.mp4"),
            scalingMode: .aspectFit
        )
        
        let updatedPref = WallpaperPreference(
            screenID: "test-screen-1",
            filePath: URL(fileURLWithPath: "/path/to/new-wallpaper.mp4"),
            scalingMode: .aspectFill
        )
        
        engine.savePreference(originalPref)
        engine.savePreference(updatedPref)
        
        let savedPrefs = engine.getSavedPreferences()
        XCTAssertEqual(savedPrefs.count, 1)
        XCTAssertEqual(savedPrefs[0].filePath, URL(fileURLWithPath: "/path/to/new-wallpaper.mp4"))
        XCTAssertEqual(savedPrefs[0].scalingMode, .aspectFill)
    }
    
    func testFileTypeDetectorImages() {
        print("Running image type detection tests")
        let jpg = URL(fileURLWithPath: "/tmp/test.jpg")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: jpg), .image)

        let png = URL(fileURLWithPath: "/tmp/test.png")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: png), .image)

        // No nested test functions here
        let heic = URL(fileURLWithPath: "/tmp/test.heic")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: heic), .image)
        
        let gif = URL(fileURLWithPath: "/tmp/test.gif")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: gif), .image)
        
        let webp = URL(fileURLWithPath: "/tmp/test.webp")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: webp), .image)
        
        let tiff = URL(fileURLWithPath: "/tmp/test.tiff")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: tiff), .image)
        
        let bmp = URL(fileURLWithPath: "/tmp/test.bmp")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: bmp), .image)
    }

    func testFileTypeDetectorVideos() {
        let mp4 = URL(fileURLWithPath: "/tmp/test.mp4")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: mp4), .video)

        let mov = URL(fileURLWithPath: "/tmp/test.mov")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: mov), .video)
        
        let m4v = URL(fileURLWithPath: "/tmp/test.m4v")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: m4v), .video)
        
        let wmv = URL(fileURLWithPath: "/tmp/test.wmv")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: wmv), .video)
        
        let avi = URL(fileURLWithPath: "/tmp/test.avi")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: avi), .video)
        
        let mkv = URL(fileURLWithPath: "/tmp/test.mkv")
        XCTAssertEqual(FileTypeDetector.determineFileType(url: mkv), .video)
    }

    func testWallpaperPreferenceCodableRoundTrip() throws {
        let pref = WallpaperPreference(screenID: "screen1", filePath: URL(fileURLWithPath: "/tmp/test.mp4"), scalingMode: .aspectFill)
        let data = try JSONEncoder().encode(pref)
        let decoded = try JSONDecoder().decode(WallpaperPreference.self, from: data)
        XCTAssertEqual(decoded.screenID, pref.screenID)
        XCTAssertEqual(decoded.filePath, pref.filePath)
        XCTAssertEqual(decoded.scalingMode, pref.scalingMode)
    }

    func testVideoScalingModeCodableRoundTrip() throws {
        let mode: VideoScalingMode = .aspectFit
        let data = try JSONEncoder().encode(mode)
        let decoded = try JSONDecoder().decode(VideoScalingMode.self, from: data)
        XCTAssertEqual(mode, decoded)
    }
    
    func testWallpaperPreferencePersistence() {
        // Create preferences for multiple screens
        let screen1Pref = WallpaperPreference(
            screenID: "screen-1",
            filePath: URL(fileURLWithPath: "/path/to/image.jpg"),
            scalingMode: .aspectFit
        )
        
        let screen2Pref = WallpaperPreference(
            screenID: "screen-2",
            filePath: URL(fileURLWithPath: "/path/to/video.mp4"),
            scalingMode: .aspectFill
        )
        
        // Save preferences
        engine.savePreference(screen1Pref)
        engine.savePreference(screen2Pref)
        
        // Retrieve and verify
        let savedPrefs = engine.getSavedPreferences()
        XCTAssertEqual(savedPrefs.count, 2)
        
        // Verify preferences are saved in order
        let found1 = savedPrefs.first { $0.screenID == "screen-1" }
        let found2 = savedPrefs.first { $0.screenID == "screen-2" }
        
        XCTAssertNotNil(found1)
        XCTAssertNotNil(found2)
        
        XCTAssertEqual(found1?.filePath, URL(fileURLWithPath: "/path/to/image.jpg"))
        XCTAssertEqual(found1?.scalingMode, .aspectFit)
        
        XCTAssertEqual(found2?.filePath, URL(fileURLWithPath: "/path/to/video.mp4"))
        XCTAssertEqual(found2?.scalingMode, .aspectFill)
    }
    
    func testScreenManagement() {
        // Create a mock screen wallpaper for testing
        let mockScreen = ScreenWallpaper(
            id: "test-screen-1",
            screenName: "Test Screen",
            screen: NSScreen.main ?? NSScreen(),
            wallpaperURL: nil,
            scalingMode: .aspectFit,
            isActive: false
        )
        
        // Add the mock screen to the engine
        if let engineImpl = engine as? WallpaperEngine {
            engineImpl.screenWallpapers = [mockScreen]
        }
        
        // Use our mock screen for testing
        let mainScreen = mockScreen
            // Test setting wallpaper
            let testURL = URL(fileURLWithPath: "/tmp/test.mp4")
            engine.setWallpaper(for: mainScreen.id, url: testURL, scalingMode: .aspectFit)
            
            // Verify screen state was updated
            if let updatedScreen = engine.screenWallpapers.first(where: { $0.id == mainScreen.id }) {
                XCTAssertEqual(updatedScreen.wallpaperURL, testURL)
                XCTAssertEqual(updatedScreen.scalingMode, .aspectFit)
            }
            
            // Test stopping wallpaper
            engine.stopWallpaper(for: mainScreen.id)
            if let stoppedScreen = engine.screenWallpapers.first(where: { $0.id == mainScreen.id }) {
                XCTAssertFalse(stoppedScreen.isActive)
            }
        }
    
    
    func testStatusUpdates() {
        // Initial status
        XCTAssertEqual(engine.status, "Ready")
        
        // Create a mock screen for testing
        let mockScreen = ScreenWallpaper(
            id: "test-screen-1",
            screenName: "Test Screen",
            screen: NSScreen.main ?? NSScreen(),
            wallpaperURL: nil,
            scalingMode: .aspectFit,
            isActive: false
        )
        
        // Add the mock screen to the engine
        if let engineImpl = engine as? WallpaperEngine {
            engineImpl.screenWallpapers = [mockScreen]
        }
        
        // Use our mock screen for testing
        let mainScreen = mockScreen
            // Set wallpaper
            let testURL = URL(fileURLWithPath: "/tmp/test.mp4")
            engine.setWallpaper(for: mainScreen.id, url: testURL, scalingMode: .aspectFit)
            
            // Status should reflect active state
            XCTAssertTrue(engine.status.contains("Active"))
            
            // Stop wallpaper
            engine.stopWallpaper(for: mainScreen.id)
            
            // Status should return to ready
            XCTAssertTrue(engine.status.contains("Ready"))
        }
    }

