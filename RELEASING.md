# Releasing Mac Usage

Source is public under MIT. The shared download website is https://usage.jerrylusato.com.
Public downloads currently use an **ad-hoc signature and are not notarized by Apple**.
The owner explicitly selects `MAC_RELEASE_MODE=adhoc` as a GitHub repository variable.
`.github/workflows/release-adhoc.yml` publishes these downloads without Apple credentials.
There is no automatic fallback from a failed notarized release. Set the mode to `notarized`
only after configuring the Apple prerequisites below; `.github/workflows/release.yml`
then performs Developer ID signing and notarization. With neither mode set, publication is skipped.

## Installing the public download

Download the universal DMG from the website or GitHub release. Open it and drag Mac Usage
into Applications, then try opening it. For an unidentified-developer block, use
**System Settings → Privacy & Security → Open Anyway** and confirm only if you trust
this project and download. Managed Macs may disallow this exception. Never disable
Gatekeeper globally or bypass malware/damaged-app alerts. See
[Apple's guidance](https://support.apple.com/102445).
Quit a running copy before replacing it; history is stored outside the app bundle.
Closing the dashboard keeps tracking running in the menu bar. Enable launch at login
and notifications in the app's Settings.

## Checks and versioning

Pull requests and `main` run Swift formatting, the complete XCTest suite, and a universal
Apple Silicon/Intel release build on a macOS 15 GitHub runner. Actions are pinned to commit
revisions and updated by Dependabot. PR builds never use signing secrets. Verification also builds an ad-hoc DMG and mounts it
read-only to verify installer layout, version, signature, and both architectures.

`version.json` is the source of truth for the marketing version and integer build number.
The initial version is 1.0.0 (build 1). For each later release, update both values and the
changelog before merging verified changes. Then tag the exact commit:

```sh
python3 scripts/release.py --validate-only
git tag v1.1.0
git push origin v1.1.0
```

Release tags must match the configured version. Do not move published tags or overwrite
release assets. Rerun failed builds before publication on the same tag; a manually dispatched
run must select a tag. Branch dispatches skip the release job. Published releases cannot
be rerun to replace assets; fixes require a new version/build number.

## Sparkle signing for both release modes

Install the website Worker with the `/appcast.xml` route before publishing this release.
Use the first changelog entry for plain text update notes, starting with a heading such as
`## 1.1.0 (build 2)` matching version.json. Notes must contain 1–1024 characters.

Once, on a trusted Mac, resolve the pinned dependency with `swift package resolve`.
Run `.build/artifacts/*/Sparkle/bin/generate_keys --account mac-usage` to generate a
dedicated Ed25519 key in the login Keychain. Configure the Mac repository with these values.

- Repository variable `SPARKLE_PUBLIC_KEY` holds the printed base64 public key.
- The `release` environment secret `SPARKLE_PRIVATE_KEY` holds the matching base64 private key.
  Restrict the environment to tags matching `v*`. Use Sparkle’s
  `generate_keys --account mac-usage -x <private-file>` in a secure temporary directory and
  pass the file on stdin to `gh secret set SPARKLE_PRIVATE_KEY --env release`. Keep a protected backup and
  remove the temporary export. Never put private material in the repository or logs.

Keep this pair stable. The signed feed is bound to `com.jeremiah.macusage` and signature
failures never expire. Losing the private key can require a manual reinstall. Both release
jobs embed the public key and sign the final DMG after all Apple signing steps. The release
script checks the DMG signature against the public key, creates and verifies a signed feed
with embedded notes, and records the feed size and SHA-256 in the manifest. Missing or
mismatched keys block publication. Sparkle signing is independent of Apple notarization.

Run `./scripts/verify-updater.sh` to build and verify the universal installer and signed
appcast with a disposable key. Never distribute the resulting test bundle or use this key
for a release. For a release rehearsal, check a previous signed build against the new feed,
verify dismissal and cancellation, then confirm restart preserves history and removes the
button. Check that corrupt feeds and downloads fail safely.

## Apple signing prerequisites

Requires an Apple Developer Program membership, a Developer ID Application certificate
with its private key exported as password-protected PKCS#12, and an App Store Connect
team API key permitted to use the notarization service. Configure GitHub repository secrets:

- `MAC_CERTIFICATE_BASE64`, `MAC_CERTIFICATE_PASSWORD`: protected certificate export.
- `MAC_SIGNING_IDENTITY`: full `Developer ID Application: ...` identity.
- `APPLE_API_KEY_BASE64`: base64 of the `.p8` private key.
- `APPLE_API_KEY_ID`, `APPLE_API_ISSUER_ID`: corresponding team key identifiers.

Do not commit any certificate/private key. The workflow uses a temporary keychain and
restricted temporary files, then removes them in an always-run cleanup step. Review
release workflow changes carefully because that workflow can use signing credentials.
Missing credentials fail the notarized release; there is no automatic ad-hoc fallback.
You do not need full Xcode on your own Mac to trigger a GitHub-hosted release.

## Installer layout

After building the app, run `./scripts/package-dmg.sh` and `./scripts/verify-dmg.sh`
on a Mac with Python 3.11+, venv and pip. The first run downloads the hash-pinned wheels
in `scripts/dmg-requirements.txt` into a virtual environment under `.build/dmg-tools`.
Both release workflows and the pull request check use these scripts. No Finder session
or desktop automation is required to build the image.

`Artwork/Installer.swift` draws the standard and Retina backgrounds in `.build/installer`.
`scripts/installer.py` uses dmgbuild to combine them into a TIFF, apply the Usage volume
icon and save the 600 × 380 Finder layout. Finder stores a fixed position in the image.
The window starts at (456, 301), centered on a 1512 × 982 point desktop. Its position
can vary relative to other screen sizes. Keep the arrow aligned with the icon centers.
Set Finder presentation on the disk image only. Changing the signed app’s Finder
attributes can break strict signature verification.

Before releasing layout changes, open the DMG and check the instruction, icons and
tagline. The read-only check verifies the volume icon, background alias, both resolutions,
window bounds, icon positions, label size and Applications link. The Sparkle updater
continues to use the signed DMG without requiring the user to drag the app.

## Release outputs and verification

Both release modes rerun tests, build both architectures, and mount the packaged DMG
read-only to verify its layout, signature, version/build, and architectures. The ad-hoc
workflow verifies `Signature=adhoc` and publishes the warning in `RELEASE-NOTES.md`.
The notarized workflow signs with hardened runtime,
notarizes the app and staples its ticket, checks Gatekeeper acceptance and the bundle
version, packages a DMG, then signs/notarizes/staples the DMG. Notarization failures block
publication. The final DMG is mounted read-only and its packaged app is verified again.
Quit the running copy before replacing it. Usage history is stored outside the app bundle.

Assets include `appcast.xml`, `mac-usage-<version>-universal.dmg`, `SHA256SUMS`, `release-manifest.json`.
The manifest includes version/build, source commit, sizes, SHA-256 hashes, `signing`
(`ad-hoc` or `developer-id`), and a boolean `notarized` status. GitHub
creates a provenance attestation for the DMG. Verify a downloaded release with:

```sh
shasum -a 256 -c SHA256SUMS
gh attestation verify mac-usage-1.1.0-universal.dmg --repo jerrylusato/mac-usage-tracker
```

For a Developer ID release only, also run `xcrun stapler validate` on the DMG.
Checksums and provenance verify integrity and build origin, not malware safety or Apple approval.

The website discovers published releases and labels their notarization status; it offers
source builds while no valid release exists. The Worker serves the signed feed unchanged. Starting with 1.1.0, users can update in the
app. Older versions need one manual or Homebrew upgrade.

## Shared Homebrew tap

`jerrylusato/homebrew-tap` maintains `Casks/mac-usage.rb` for the universal DMG. Users install
with `brew install --cask jerrylusato/tap/mac-usage` and upgrade with `brew update` followed
by `brew upgrade --cask mac-usage`. Quit the app before upgrading. A manually installed
app can conflict with the first Homebrew installation; move only the app bundle aside.
History is outside the bundle and normal uninstall preserves it. No Gatekeeper bypass
is performed by the cask; the ad-hoc release's manual approval requirement still applies.

The tap owns daily release discovery at 03:43 UTC (06:43 EAT) and can also be refreshed with **Run workflow**.
It verifies release metadata, SHA-256, and build provenance for the exact commit/tag and
release workflow before proposing only a version/checksum change. Homebrew validation
and installation checks protect the tap's main branch. Unattended PR creation/auto-merge
requires the tap's Actions PR permission and auto-merge settings; see its README for
setup status. Mac release jobs need no cross-repository token or extra signing credential.
Do not move tags or replace assets: the updater rejects replacements and downgrades.
