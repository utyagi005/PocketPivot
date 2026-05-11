#!/bin/zsh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/PocketPivot.xcodeproj"
SCHEME="PocketPivot"
SIMULATOR_NAME="iPhone 17 Pro Max"
DERIVED_DATA_PATH="$ROOT_DIR/.derivedData/store-screenshots"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/Debug-iphonesimulator/PocketPivot.app"
OUTPUT_DIR="$ROOT_DIR/AppStoreAssets/StoreScreenshots"
SIMULATOR_UDID="$(xcrun simctl list devices available | grep "$SIMULATOR_NAME" | head -n 1 | sed -E 's/.*\(([0-9A-F-]+)\).*/\1/')"

if [[ -z "$SIMULATOR_UDID" ]]; then
  echo "Could not find an available simulator named '$SIMULATOR_NAME'."
  exit 1
fi

mkdir -p "$OUTPUT_DIR"

echo "Building Pocket Pivot for $SIMULATOR_NAME..."
xcodebuild \
  -project "$PROJECT_PATH" \
  -scheme "$SCHEME" \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$SIMULATOR_UDID" \
  -derivedDataPath "$DERIVED_DATA_PATH" \
  build > /tmp/pocketpivot-store-shots-build.log

if [[ ! -d "$APP_PATH" ]]; then
  echo "Built app not found at $APP_PATH"
  exit 1
fi

echo "Booting simulator $SIMULATOR_NAME..."
xcrun simctl boot "$SIMULATOR_UDID" >/dev/null 2>&1 || true
open -a Simulator >/dev/null 2>&1 || true

echo "Installing fresh app build..."
xcrun simctl terminate "$SIMULATOR_UDID" com.nodeskio.pocketpivot >/dev/null 2>&1 || true
xcrun simctl uninstall "$SIMULATOR_UDID" com.nodeskio.pocketpivot >/dev/null 2>&1 || true
xcrun simctl install "$SIMULATOR_UDID" "$APP_PATH"

capture_preset() {
  local preset="$1"
  local filename="$2"

  echo "Capturing $preset -> $filename"
  xcrun simctl terminate "$SIMULATOR_UDID" com.nodeskio.pocketpivot >/dev/null 2>&1 || true
  SIMCTL_CHILD_POCKETPIVOT_SCREENSHOT_PRESET="$preset" xcrun simctl launch "$SIMULATOR_UDID" com.nodeskio.pocketpivot >/tmp/pocketpivot-launch.log
  sleep 3
  xcrun simctl io "$SIMULATOR_UDID" screenshot "$OUTPUT_DIR/$filename"
}

capture_preset arcade_showcase 01-arcade-hero.png
capture_preset daily_showcase 02-daily-challenge.png
capture_preset gameover_showcase 03-save-the-run.png
capture_preset leaderboard_showcase 04-hall-of-fame-share.png
capture_preset interaction_showcase 05-tap-pivot-clear.png

echo "Finished. Screenshots exported to $OUTPUT_DIR"
