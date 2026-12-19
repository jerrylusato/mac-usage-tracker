#!/bin/sh
# Exercise signing with a disposable key. Never publish these artifacts.
set -eu
cd "$(dirname "$0")/.."
pair=$(swift -e '
import CryptoKit
import Foundation
let key = Curve25519.Signing.PrivateKey()
print(key.rawRepresentation.base64EncodedString(), key.publicKey.rawRepresentation.base64EncodedString())')
export SPARKLE_PUBLIC_KEY="${pair#* }"
export UPDATE_SIGNING_REQUIRED=1
./scripts/build-app.sh
./scripts/package-dmg.sh
./scripts/verify-dmg.sh
version=$(plutil -extract version raw -o - version.json)
SPARKLE_PRIVATE_KEY="${pair% *}" python3 scripts/release.py --signing ad-hoc --tag "v$version" "dist/mac-usage-$version-universal.dmg"
