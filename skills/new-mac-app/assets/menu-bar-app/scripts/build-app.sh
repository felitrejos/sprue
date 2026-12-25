#!/bin/zsh
# Builds build/__APP__.app from project.yml. Pass --install to copy it to /Applications.
set -euo pipefail

cd "$(dirname "$0")/.."
xcodegen generate --quiet
xcodebuild -quiet -project __APP__.xcodeproj -scheme __APP__ -configuration Release \
    -derivedDataPath build/xcode -destination 'generic/platform=macOS' build

rm -rf build/__APP__.app
cp -R build/xcode/Build/Products/Release/__APP__.app build/__APP__.app

if [[ "${1:-}" == "--install" ]]; then
    rm -rf /Applications/__APP__.app
    cp -R build/__APP__.app /Applications/
    echo "Installed /Applications/__APP__.app"
else
    echo "Built build/__APP__.app"
fi
