#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
VERSION=$(plutil -extract version raw -o - version.json)
test -d 'dist/Mac Usage.app'
mkdir -p .build/installer
swift Artwork/Installer.swift .build/installer
./scripts/installer.sh build "dist/mac-usage-$VERSION-universal.dmg"
