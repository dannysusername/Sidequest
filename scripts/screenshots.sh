#!/usr/bin/env bash
# Builds QuestPin for the simulator and screenshots every map style and the main screens.
# Usage: scripts/screenshots.sh <simulator-udid> <output-folder>
set -euo pipefail
UDID="$1"
OUT="$2"
BUNDLE=com.dannysusername.questpin
mkdir -p "$OUT"

xcodebuild build \
  -project QuestPin.xcodeproj -scheme QuestPin \
  -destination "id=$UDID" -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO -quiet
APP=build/Build/Products/Debug-iphonesimulator/QuestPin.app

xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 || true
xcrun simctl install "$UDID" "$APP"
xcrun simctl privacy "$UDID" grant location "$BUNDLE" || true
xcrun simctl location "$UDID" set 25.7617,-80.1918

shot() {
  local name="$1"; shift
  xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
  xcrun simctl launch "$UDID" "$BUNDLE" -QPDemo YES "$@" >/dev/null
  sleep 9
  xcrun simctl io "$UDID" screenshot "$OUT/$name.png" >/dev/null
  echo "shot $name"
}

for theme in sunsetSyndicate extractionOps blockWorld stormCircle emberRealm pixelQuest orbitalHUD dustRunner; do
  shot "theme-$theme" -themeID "$theme"
done

shot sheet-themes   -themeID sunsetSyndicate -QPSheet themes
shot sheet-create   -themeID sunsetSyndicate -QPSheet create
shot sheet-list     -themeID extractionOps  -QPSheet list
shot sheet-profile  -themeID blockWorld     -QPSheet profile
shot sheet-paste    -themeID stormCircle    -QPSheet importLink
shot sheet-incoming -themeID orbitalHUD     -QPSheet incoming
shot sheet-create-light -themeID stormCircle -QPSheet create
shot result-passed  -themeID sunsetSyndicate -QPResult passed
shot result-failed  -themeID dustRunner     -QPResult failed

# A mission link arriving from a friend, on a fresh launch without demo data.
PAYLOAD=$(python3 -c '
import base64, json
p = {"v": 1, "t": "Taco Run", "o": "Bring back three al pastor tacos.", "la": 25.7652, "lo": -80.1891,
     "p": "Taqueria", "r": 50, "rw": 900, "tl": 25, "df": "hard", "f": "Marco"}
print(base64.urlsafe_b64encode(json.dumps(p, sort_keys=True).encode()).decode().rstrip("="))')
xcrun simctl terminate "$UDID" "$BUNDLE" >/dev/null 2>&1 || true
xcrun simctl launch "$UDID" "$BUNDLE" -themeID orbitalHUD >/dev/null
sleep 6
xcrun simctl openurl "$UDID" "questpin://mission?d=$PAYLOAD"
sleep 4
xcrun simctl io "$UDID" screenshot "$OUT/incoming-link.png" >/dev/null
echo "shot incoming-link"

# The app's console, in case something went wrong at launch.
xcrun simctl spawn "$UDID" log show --last 5m --style compact \
  --predicate 'process == "QuestPin"' > "$OUT/app-log.txt" 2>&1 || true

# Small JPEG copies printed into the job log, for reviewers who can't download artifacts.
if [ "${PRINT_SHOTS:-0}" = "1" ]; then
  mkdir -p "$OUT/small"
  for f in "$OUT"/*.png; do
    name=$(basename "$f" .png)
    sips -s format jpeg -s formatOptions 70 --resampleWidth 560 "$f" --out "$OUT/small/$name.jpg" >/dev/null
    echo "=====SHOT $name"
    base64 -i "$OUT/small/$name.jpg" | tr -d '\n'
    echo
    echo "=====END $name"
  done
  echo "=====LOG"
  tail -n 200 "$OUT/app-log.txt" || true
  echo "=====ENDLOG"
fi
