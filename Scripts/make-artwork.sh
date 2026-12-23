#!/bin/bash
# Redraws the app icon and the disk image's window. Run it after changing the logo, wordmark or colors.
set -euo pipefail
cd "$(dirname "$0")/.."
tools=$(mktemp -d)
trap 'rm -rf "$tools"' EXIT

draw() {
    swiftc -parse-as-library -swift-version 6 -target "$(uname -m)-apple-macos14.0" -o "$tools/$1" \
        "Scripts/$1.swift" App/Appearance/{LogoMark,Wordmark,Theme}.swift
    "$tools/$1" "$2"
    echo "Drew $2"
}
draw make-icon App/Resources/AppIcon.icon/Assets/logo.svg & icon=$!
draw make-dmg-background Design/dmg/background.png & background=$!
wait "$icon"
wait "$background"
