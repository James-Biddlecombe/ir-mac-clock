#!/bin/bash

# Build script for Clock Overlay macOS App

set -e

APP_NAME="ClockOverlay"
BUNDLE_NAME="${APP_NAME}.app"
CONTENTS_DIR="${BUNDLE_NAME}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

echo "Building ${BUNDLE_NAME}..."

# Create app bundle structure
mkdir -p "${MACOS_DIR}"
mkdir -p "${RESOURCES_DIR}"

# Compile the Swift code
echo "Compiling Swift code..."
swiftc -o "${MACOS_DIR}/${APP_NAME}" main.swift -framework AppKit

# Create app icon
echo "Creating app icon..."
swift create_app_icon.swift

# Create ICNS file if iconutil is available, otherwise use PNG
if command -v iconutil &> /dev/null && [ -f "AppIcon.png" ]; then
    echo "Creating ICNS file..."
    mkdir -p AppIcon.iconset
    
    # Create different sizes for ICNS
    sips -z 16 16 AppIcon.png --out AppIcon.iconset/icon_16x16.png
    sips -z 32 32 AppIcon.png --out AppIcon.iconset/icon_16x16@2x.png
    sips -z 32 32 AppIcon.png --out AppIcon.iconset/icon_32x32.png
    sips -z 64 64 AppIcon.png --out AppIcon.iconset/icon_32x32@2x.png
    sips -z 128 128 AppIcon.png --out AppIcon.iconset/icon_128x128.png
    sips -z 256 256 AppIcon.png --out AppIcon.iconset/icon_128x128@2x.png
    sips -z 256 256 AppIcon.png --out AppIcon.iconset/icon_256x256.png
    sips -z 512 512 AppIcon.png --out AppIcon.iconset/icon_256x256@2x.png
    sips -z 512 512 AppIcon.png --out AppIcon.iconset/icon_512x512.png
    sips -z 1024 1024 AppIcon.png --out AppIcon.iconset/icon_512x512@2x.png
    
    iconutil -c icns AppIcon.iconset -o "${RESOURCES_DIR}/AppIcon.icns"
    rm -rf AppIcon.iconset
    ICON_FILE="AppIcon.icns"
else
    # Fallback to PNG
    if [ -f "AppIcon.png" ]; then
        cp AppIcon.png "${RESOURCES_DIR}/AppIcon.png"
        ICON_FILE="AppIcon.png"
    fi
fi

# Create Info.plist
cat > "${CONTENTS_DIR}/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.clockoverlay.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>10.14</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>LSUIElement</key>
    <true/>
EOF

# Add icon reference if icon was created
if [ -n "$ICON_FILE" ]; then
    # Remove extension for CFBundleIconFile
    ICON_NAME="${ICON_FILE%.*}"
    cat >> "${CONTENTS_DIR}/Info.plist" <<EOF
    <key>CFBundleIconFile</key>
    <string>${ICON_NAME}</string>
    <key>CFBundleIconName</key>
    <string>${ICON_NAME}</string>
EOF
fi

cat >> "${CONTENTS_DIR}/Info.plist" <<EOF
</dict>
</plist>
EOF

echo "✅ Build complete! App bundle created at ${BUNDLE_NAME}"
echo ""
echo "To run: open ${BUNDLE_NAME}"
echo "Or drag ${BUNDLE_NAME} to your Applications folder"

