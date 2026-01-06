#!/bin/bash

# Build script for LiveWallpaper macOS app
echo "Building LiveWallpaper..."

cd "$(dirname "$0")"

# Create build directory and app bundle structure
mkdir -p build/LiveWallpaper.app/Contents/MacOS
mkdir -p build/LiveWallpaper.app/Contents/Resources

# Compile the Swift code
# Find all Swift files recursively
SWIFT_FILES=$(find Sources -name "*.swift" -type f)

swiftc \
    -o build/LiveWallpaper.app/Contents/MacOS/LiveWallpaper \
    -parse-as-library \
    -target x86_64-apple-macosx13.0 \
    $SWIFT_FILES \
    -framework Foundation \
    -framework AppKit \
    -framework SwiftUI \
    -framework AVFoundation \
    -framework AVKit \
    -framework UniformTypeIdentifiers

if [ $? -eq 0 ]; then
    # Create Info.plist with privacy usage descriptions
    cat > build/LiveWallpaper.app/Contents/Info.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>LiveWallpaper</string>
    <key>CFBundleIdentifier</key>
    <string>com.github.cesardariogar.livewallpaper</string>
    <key>CFBundleName</key>
    <string>LiveWallpaper</string>
    <key>CFBundleDisplayName</key>
    <string>LiveWallpaper</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleSignature</key>
    <string>????</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
</dict>
</plist>
EOF

    # Copy icon if it exists
    if [ -f "Resources/AppIcon.icns" ]; then
        cp "Resources/AppIcon.icns" build/LiveWallpaper.app/Contents/Resources/AppIcon.icns
        echo "📱 Custom icon applied from Resources/"
    elif [ -f "resources/AppIcon.icns" ]; then
        cp "resources/AppIcon.icns" build/LiveWallpaper.app/Contents/Resources/AppIcon.icns
        echo "📱 Custom icon applied from resources/"
    elif [ -f "AppIcon.icns" ]; then
        cp "AppIcon.icns" build/LiveWallpaper.app/Contents/Resources/AppIcon.icns
        echo "📱 Custom icon applied from project root"
    else
        echo "ℹ️  No custom icon found (place AppIcon.icns in project root, Resources/, or resources/ folder)"
    fi
    
    # Also create a simple executable for backward compatibility
    ln -sf LiveWallpaper.app/Contents/MacOS/LiveWallpaper build/LiveWallpaper
    
    echo "✅ Build successful!"
    echo "App bundle created at: build/LiveWallpaper.app"
    echo "To run the app: open build/LiveWallpaper.app"
    echo "Or use: ./build/LiveWallpaper"
else
    echo "❌ Build failed!"
    exit 1
fi
