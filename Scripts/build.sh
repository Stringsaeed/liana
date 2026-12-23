#!/bin/bash
# Builds Liana.app into build/.
# Usage: Scripts/build.sh [Debug|Release]
#
# macOS ties privacy permissions to the signature, and an ad-hoc signature changes with every build.
# So this signs with your Apple Development certificate when there is one. Set SIGN_IDENTITY to
# choose another ("-" for ad-hoc).
set -euo pipefail
cd "$(dirname "$0")/.."

configuration="${1:-Release}"
if [[ -z "${SIGN_IDENTITY:-}" ]]; then
    SIGN_IDENTITY=$(security find-identity -v -p codesigning | awk '/"Apple Development:/ {print $2; exit}')
fi
xcodegen generate --quiet
xcodebuild -project Liana.xcodeproj -scheme Liana -configuration "$configuration" \
    -derivedDataPath build/DerivedData -quiet \
    CODE_SIGN_IDENTITY="${SIGN_IDENTITY:--}" build

rm -rf build/Liana.app
cp -R "build/DerivedData/Build/Products/$configuration/Liana.app" build/Liana.app
echo "Built build/Liana.app ($configuration)"
