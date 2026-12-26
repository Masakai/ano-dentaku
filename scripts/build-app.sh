#!/bin/bash
# リリースビルドして build/Ano Dentaku.app を作る。
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product CalcApp
app="build/Ano Dentaku.app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/CalcApp" "$app/Contents/MacOS/AnoDentaku"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>AnoDentaku</string>
    <key>CFBundleIdentifier</key><string>local.anodentaku</string>
    <key>CFBundleName</key><string>Ano Dentaku</string>
    <key>CFBundleDevelopmentRegion</key><string>ja</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>15.0</string>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$app"
echo "作成しました: $app"
