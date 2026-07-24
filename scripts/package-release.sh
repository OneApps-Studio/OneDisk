#!/bin/zsh

set -euo pipefail

if [[ $# -ne 1 ]]; then
  print -u2 "Usage: scripts/package-release.sh <version>"
  exit 64
fi

readonly VERSION="$1"
readonly REPOSITORY_ROOT="${0:A:h:h}"
readonly PROJECT_PATH="$REPOSITORY_ROOT/OneDisk.xcodeproj"
readonly DERIVED_DATA="$REPOSITORY_ROOT/.release-build/DerivedData"
readonly STAGING_DIRECTORY="$REPOSITORY_ROOT/.release-build/dmg-root"
readonly OUTPUT_DIRECTORY="$REPOSITORY_ROOT/releases"
readonly APP_PATH="$DERIVED_DATA/Build/Products/Release/OneDisk.app"
readonly ZIP_PATH="$REPOSITORY_ROOT/.release-build/OneDisk-$VERSION.zip"
readonly DMG_PATH="$OUTPUT_DIRECTORY/OneDisk-$VERSION.dmg"
readonly SIGNING_IDENTITY="Developer ID Application"

for tool in xcodebuild codesign ditto hdiutil spctl xcrun asc jq shasum; do
  if ! command -v "$tool" >/dev/null; then
    print -u2 "Missing required tool: $tool"
    exit 69
  fi
done

mkdir -p "$OUTPUT_DIRECTORY" "$REPOSITORY_ROOT/.release-build"
rm -rf "$DERIVED_DATA" "$STAGING_DIRECTORY"
rm -f "$ZIP_PATH" "$DMG_PATH" "$DMG_PATH.sha256"

xcodebuild \
  -project "$PROJECT_PATH" \
  -scheme OneDisk \
  -configuration Release \
  -destination "generic/platform=macOS" \
  -derivedDataPath "$DERIVED_DATA" \
  clean build

readonly BUILT_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP_PATH/Contents/Info.plist")
if [[ "$BUILT_VERSION" != "$VERSION" ]]; then
  print -u2 "Built version $BUILT_VERSION does not match requested version $VERSION"
  exit 65
fi

codesign --verify --deep --strict --verbose=2 "$APP_PATH"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

readonly APP_NOTARY_RESULT="$REPOSITORY_ROOT/.release-build/app-notarization.json"
asc notarization submit --file "$ZIP_PATH" --wait --timeout 1h --output json > "$APP_NOTARY_RESULT"
if ! jq -e '.. | strings | ascii_downcase | select(. == "accepted")' "$APP_NOTARY_RESULT" >/dev/null; then
  print -u2 "App notarization was not accepted. See $APP_NOTARY_RESULT"
  exit 70
fi

xcrun stapler staple "$APP_PATH"
xcrun stapler validate "$APP_PATH"
spctl --assess --type execute --verbose=4 "$APP_PATH"

mkdir -p "$STAGING_DIRECTORY"
ditto "$APP_PATH" "$STAGING_DIRECTORY/OneDisk.app"
ln -s /Applications "$STAGING_DIRECTORY/Applications"
hdiutil create \
  -volname "OneDisk $VERSION" \
  -srcfolder "$STAGING_DIRECTORY" \
  -format UDZO \
  -ov \
  "$DMG_PATH"

codesign --force --sign "$SIGNING_IDENTITY" --timestamp "$DMG_PATH"
codesign --verify --strict --verbose=2 "$DMG_PATH"

readonly DMG_NOTARY_RESULT="$REPOSITORY_ROOT/.release-build/dmg-notarization.json"
asc notarization submit --file "$DMG_PATH" --wait --timeout 1h --output json > "$DMG_NOTARY_RESULT"
if ! jq -e '.. | strings | ascii_downcase | select(. == "accepted")' "$DMG_NOTARY_RESULT" >/dev/null; then
  print -u2 "DMG notarization was not accepted. See $DMG_NOTARY_RESULT"
  exit 70
fi

xcrun stapler staple "$DMG_PATH"
xcrun stapler validate "$DMG_PATH"
spctl --assess --type open --context context:primary-signature --verbose=4 "$DMG_PATH"

(
  cd "$OUTPUT_DIRECTORY"
  shasum -a 256 "OneDisk-$VERSION.dmg" > "OneDisk-$VERSION.dmg.sha256"
)

print "Release artifact: $DMG_PATH"
print "Checksum: $DMG_PATH.sha256"
