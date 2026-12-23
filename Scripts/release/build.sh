#!/usr/bin/env bash
# Builds a signed, notarized, universal Liana release into dist/.
#
# Same script in CI (.github/workflows/build-macos.yml) and on a Mac. Needs:
#   APPLE_SIGNING_IDENTITY   "Developer ID Application: … (TEAMID)", or a certificate SHA-1. On a Mac
#                            it defaults to the newest Developer ID certificate in your keychain.
# and, for notarization, either
#   NOTARY_PROFILE           a profile saved with `xcrun notarytool store-credentials`, or
#   APPLE_API_KEY            App Store Connect API key ID
#   APPLE_API_ISSUER         App Store Connect issuer ID
#   APPLE_API_KEY_PATH       path to the AuthKey_<id>.p8 file
# CI also sets APPLE_CERTIFICATE / APPLE_CERTIFICATE_PASSWORD (base64 .p12), which goes into a
# throwaway keychain.
# Optional: SKIP_NOTARIZE=1 for a quick signed build.
set -euo pipefail

cd "$(dirname "$0")/../.."
ROOT=$PWD
VERSION=$(sed -n 's/^ *MARKETING_VERSION: *"\([^"]*\)".*/\1/p' project.yml)
DIST=$ROOT/dist
DERIVED=$ROOT/build/Release
APP=$DERIVED/Build/Products/Release/Liana.app
DMG=$DIST/Liana_${VERSION}_universal.dmg
WORK=$(mktemp -d)
KEYCHAIN=

die() { echo "error: $*" >&2; exit 1; }
cleanup() {
  if [[ -n $KEYCHAIN ]]; then
    security list-keychains -d user -s "${KEYCHAINS[@]}"
    security delete-keychain "$KEYCHAIN" || true
  fi
  rm -rf "$WORK"
}
trap cleanup EXIT

[[ -n $VERSION ]] || die "no MARKETING_VERSION in project.yml"

NOTARY=()
if [[ "${SKIP_NOTARIZE:-}" != 1 ]]; then
  if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    NOTARY=(--keychain-profile "$NOTARY_PROFILE")
  else
    for name in APPLE_API_KEY APPLE_API_ISSUER APPLE_API_KEY_PATH; do
      [[ -n "${!name:-}" ]] || die "$name is not set (or set NOTARY_PROFILE, or SKIP_NOTARIZE=1)"
    done
    NOTARY=(--key "$APPLE_API_KEY_PATH" --key-id "$APPLE_API_KEY" --issuer "$APPLE_API_ISSUER")
  fi
fi

if [[ -n "${APPLE_CERTIFICATE:-}" ]]; then
  KEYCHAINS=()
  while IFS= read -r line; do KEYCHAINS+=("$line"); done < <(security list-keychains -d user | sed 's/^ *"//; s/"$//')
  PASSWORD=$(uuidgen)
  security create-keychain -p "$PASSWORD" "$WORK/release.keychain-db"
  KEYCHAIN=$WORK/release.keychain-db
  security set-keychain-settings -lut 7200 "$KEYCHAIN"
  security unlock-keychain -p "$PASSWORD" "$KEYCHAIN"
  printf '%s' "$APPLE_CERTIFICATE" | base64 --decode > "$WORK/certificate.p12"
  security import "$WORK/certificate.p12" -k "$KEYCHAIN" -P "${APPLE_CERTIFICATE_PASSWORD:-}" -T /usr/bin/codesign >/dev/null
  rm "$WORK/certificate.p12"
  # Without this, codesign waits for someone to click Allow.
  security set-key-partition-list -S apple-tool:,apple: -s -k "$PASSWORD" "$KEYCHAIN" >/dev/null
  security list-keychains -d user -s "$KEYCHAIN" "${KEYCHAINS[@]}"
fi
IDENTITY=${APPLE_SIGNING_IDENTITY:-$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ {id=$2} END {print id}')}
[[ -n $IDENTITY ]] || die "there's no Developer ID Application certificate; set APPLE_SIGNING_IDENTITY"

notarize() {
  local result id status
  echo "==> Notarizing $(basename "$1")"
  # A rejected submission still exits with 0, so read the answer.
  result=$(xcrun notarytool submit "$1" "${NOTARY[@]}" --wait --timeout 30m --output-format json)
  id=$(plutil -extract id raw -o - - <<<"$result")
  status=$(plutil -extract status raw -o - - <<<"$result")
  echo "    $status ($id)"
  if [[ $status != Accepted ]]; then
    xcrun notarytool log "$id" "${NOTARY[@]}" >&2 || true
    die "Apple didn't accept $(basename "$1")"
  fi
}

echo "==> Liana $VERSION (universal)"
rm -rf "$DIST" "$APP"
mkdir -p "$DIST"
xcodegen generate --quiet
# Leaving out the base entitlements drops get-task-allow, a debugging aid that Apple rejects.
xcodebuild -project Liana.xcodeproj -scheme Liana -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$DERIVED" -quiet \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CURRENT_PROJECT_VERSION="${VERSION%%-*}" \
  CODE_SIGN_IDENTITY="$IDENTITY" OTHER_CODE_SIGN_FLAGS=--timestamp CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  build

# The app gets its own ticket, so it opens offline after it's copied out of the disk image.
if [[ "${SKIP_NOTARIZE:-}" != 1 ]]; then
  ditto -c -k --keepParent "$APP" "$WORK/Liana.zip"
  notarize "$WORK/Liana.zip"
  xcrun stapler staple -q "$APP"
fi

echo "==> Making the disk image"
Scripts/release/make-dmg.sh "$APP" "$DMG"
codesign --sign "$IDENTITY" --timestamp "$DMG"
# People open the disk image first, so it's notarized too.
if [[ "${SKIP_NOTARIZE:-}" != 1 ]]; then
  notarize "$DMG"
  xcrun stapler staple -q "$DMG"
fi

echo "==> Verifying"
codesign --verify --deep --strict "$APP"
codesign --verify --strict "$DMG"
BINARY=$APP/Contents/MacOS/Liana
ARCHS=" $(lipo -archs "$BINARY") "
[[ $ARCHS == *" arm64 "* && $ARCHS == *" x86_64 "* ]] || die "not a universal binary"
SIGNATURE=$(codesign -dvv "$APP" 2>&1)
[[ $SIGNATURE == *"(runtime)"* ]] || die "the hardened runtime is off"
[[ $SIGNATURE == *"Authority=Developer ID Application"* ]] || die "not signed with a Developer ID certificate"
ENTITLEMENTS=$(codesign -d --entitlements - --xml "$APP" 2>/dev/null || true)
[[ $ENTITLEMENTS != *get-task-allow* ]] || die "the app still has the get-task-allow entitlement"
if [[ "${SKIP_NOTARIZE:-}" != 1 ]]; then
  xcrun stapler validate -q "$APP"
  xcrun stapler validate -q "$DMG"
  spctl --assess --type execute --verbose=2 "$APP"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
fi

(cd "$DIST" && shasum -a 256 Liana_* > SHA256SUMS.txt)
echo "==> Done"
ls -lh "$DIST"
