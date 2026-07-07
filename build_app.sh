#!/bin/bash
set -e

# Configuration
APP_NAME="XLIFFEditor"
BUNDLE_ID="com.bobak.xliff-editor"
BUILD_DIR=".build"
RELEASE_DIR="$BUILD_DIR/release"
APP_BUNDLE="$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
PLIST_FILE="$CONTENTS_DIR/Info.plist"

echo "=== Building $APP_NAME in Release mode ==="
swift build -c release

echo "=== Creating App Bundle Directory Structure ==="
# Clean existing bundle
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR"

echo "=== Copying Binary ==="
cp "$RELEASE_DIR/xliff-editor" "$MACOS_DIR/XLIFFEditor"

echo "=== Generating Info.plist ==="
cat <<EOF > "$PLIST_FILE"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>XLIFFEditor</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleName</key>
    <string>XLIFF Editor</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleSignature</key>
    <string>????</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>XLIFF Document</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Owner</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>org.oasis-open.xliff</string>
                <string>public.xml</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

echo "=== Success! ==="
echo "Application bundled successfully at: $(pwd)/$APP_BUNDLE"
echo "You can open it with: open $APP_BUNDLE"
echo "Or reveal it in Finder: open ."
