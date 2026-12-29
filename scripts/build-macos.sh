#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${1:-dist/macos-arm64}"
export PATH="$HOME/.blood/bin:$PATH"

echo "==> Checking Blood toolchain..."
blood --version

echo "==> Fetching locked Blood packages..."
blood pkg fetch

echo "==> Running tests..."
blood test

echo "==> Building release macOS arm64 .app bundle (Metal native UI, no Terminal window)..."
APP_BUNDLE="$OUT_DIR/Blood VNC Viewer.app"
rm -rf "$APP_BUNDLE" "$OUT_DIR/blood-vnc" "$OUT_DIR/app-icon-64.png"
mkdir -p "$OUT_DIR/blood_vnc_data/snapshots" "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

blood build --release -o "$APP_BUNDLE/Contents/MacOS/blood-vnc"
cp README.md "$OUT_DIR/README.md"
cp assets/AppIcon.icns "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
cp assets/app-icon-64.png "$APP_BUNDLE/Contents/Resources/app-icon-64.png"

cat > "$APP_BUNDLE/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>Blood VNC Viewer</string>
    <key>CFBundleDisplayName</key>
    <string>Blood VNC Viewer</string>
    <key>CFBundleIdentifier</key>
    <string>dev.blood.vncviewer</string>
    <key>CFBundleVersion</key>
    <string>0.1.1</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.1</string>
    <key>CFBundleExecutable</key>
    <string>blood-vnc</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

ARCHIVE="dist/blood-vnc-macos-arm64-portable.tar.gz"
tar -czf "$ARCHIVE" -C "$OUT_DIR" .

echo "==> Built portable macOS bundle:"
echo "    App:     $APP_BUNDLE"
echo "    Archive: $ARCHIVE"
