# Mac Usage

A native macOS companion to [Phone Usage](https://github.com/jerrylusato/phone-usage-tracker).
Tracks active foreground application time, with a dashboard, Monday–Sunday charts, history,
JSON export, manual monthly deletion, and daily/weekly notification summaries.

## Download and install

Get the universal Mac download at [usage.jerrylusato.com](https://usage.jerrylusato.com).
**Not notarized by Apple — manual approval required.** Open the DMG, drag **Mac Usage**
on the left to **Applications** on the right, then open the app from Applications.
If Apple cannot verify the app, follow the [first-open instructions](https://usage.jerrylusato.com/#mac-first-open)
only if you trust the download.
See [installation and verification details](RELEASING.md#installing-the-public-download).

Alternatively, install with the shared [Homebrew tap](https://github.com/jerrylusato/homebrew-tap):

```sh
brew install --cask jerrylusato/tap/mac-usage
brew update
brew upgrade --cask mac-usage
```

Quit the app before upgrading. The same macOS first-launch approval applies. If you
already installed manually, move that app bundle aside first; your history is stored separately.


## Visual identity

The signed app includes the ten-size `Artwork/Usage.icns` icon and a monochrome
`Artwork/UsageTemplate.svg` for the system menu bar. Keep the editable `Artwork/Usage.svg`
alongside the icon. The installer check compares both bundled assets to the originals.
`Sources/MacUsageTracker/Brand.swift` uses forest (#074638), teal (#168267) and mint
(#79E6C4) for controls and charts. The logo uses ivory (#FFFAF0), and window surfaces
adapt to **Settings → Appearance**. **System** (the default) follows macOS. **Light**
and **Dark** override it for the dashboard and Settings. Changes take effect in all open
windows immediately. The app restores your choice at launch. Returning to **System** clears
the app-wide override.

## Software updates

Install 1.1.0 manually once over older versions. From 1.1.0, a newer version adds **Update**
to the toolbar and menu bar. Review the release notes and size before choosing **Update now**.
You can cancel the download. Once staged, restart to update immediately, cancel the update,
or quit later to finish installation. History stays in Application Support.

Open **Settings → Software updates** to check manually, see the last successful check or
turn off automatic checks. Checks run daily by default while the app is running. Only updates
contact the network. Cloudflare serves the update feed and GitHub serves downloads. They may
receive ordinary request headers and your IP address. No usage data is sent.
Homebrew users can disable automatic checks and continue upgrading through the cask.

## Build and run

Requires macOS 13+ and Swift 5.10 or newer. Building needs Xcode Command Line Tools;
`swift test` also needs a full Xcode installation providing XCTest.

```sh
swift test
./scripts/build-app.sh
open "dist/Mac Usage.app"
```

Copy `dist/Mac Usage.app` to `/Applications` for regular use. Open **Mac Usage → Settings**
to enable launch at login, allow notifications, and choose the idle timeout. Closing the
dashboard keeps tracking running in the menu bar; **Quit Mac Usage** stops it.
The build embeds a checksum-pinned Sparkle framework and produces an ad-hoc signed app for
local use. Without `SPARKLE_PUBLIC_KEY`, the updater is disabled. See [release setup](RELEASING.md)
for signing and testing with an isolated key.
The build supports both Apple Silicon and Intel. Versions come from `version.json`.
GitHub Actions tests and builds universal DMGs. Current public downloads use an ad-hoc
signature; a separate Developer ID signing and notarization workflow is available for later.

## What is counted

The previous foreground app accrues time between five-second samples and app activation
notifications. Counting stops after two minutes without input by default (configurable to
one or five minutes), on display/system sleep, when the user session becomes inactive, or
when paused. The grace period before the idle threshold counts as active time, so passive
reading beyond that threshold is excluded. App sessions start on app switches or after a
tracking interruption; they are not window changes or individual clicks.

Polling gaps over 12 seconds are discarded. There is no historical macOS Screen Time import,
no backfill while the app is closed, and no tracking before first launch. Time is attributed
across day/month boundaries using the current local calendar and time zone. This measures
active app time, which can differ from Apple's Screen Time and from physical display-on time.
Short switches can be bounded by event/poll timing. Browser usage is grouped by browser app,
without individual website tracking.

## History and privacy

The app records only app name, bundle identifier, session ID, and start/end timestamps.
It does not inspect app contents, window titles, websites, clipboard, or keystrokes, and
includes no analytics. Internet access is limited to software updates. No Accessibility or Screen Recording access is
requested. macOS input idle counters are used without installing a keyboard event tap.

History is stored in `~/Library/Application Support/MacUsageTracker/sessions.json`, written
atomically every 30 seconds and when pausing, sleeping, or quitting. A crash can lose the
latest unsaved interval. An unreadable history file stops tracking to avoid overwriting it.
History is retained until you delete a month from the **History** view; deletion requires
confirmation. Export saves all recorded sessions through the system file picker. Removing
the app does not remove its Application Support data. Exported data is personal: do not commit it.

## Reports

Allow notifications in Settings. Weekly reports are enabled by default and cover the previous
complete Monday–Sunday week. Optional daily reports cover yesterday. Both are checked after
09:00 local time while the app is running and awake. A daily report can arrive later the same
day; weekly delivery requires the app to run on Monday after 09:00. Missed days are not replayed.
The notification lists total active time and the top three apps. Report delivery markers,
idle timeout, and report preferences live in macOS UserDefaults. Launch at login uses
`SMAppService`; macOS may require approval under System Settings → General → Login Items.

## Source layout and verification

- `Sources/UsageCore`: recording and calendar aggregation without UI dependencies.
- `Sources/MacUsageTracker`: SwiftUI dashboard, menu bar, collection, storage, and reports.
- `Tests/UsageCoreTests`: idle, gap, app-switch, and calendar-boundary regression tests.
- `scripts/build-app.sh`: universal release build, app bundle, and local signing.
- `scripts/package-dmg.sh` and `Artwork/Installer.swift`: 600 × 380 Finder window with a
  Retina background, app icon and Applications shortcut. [Packaging](RELEASING.md#installer-layout)
  requires Python 3.11+ with venv and pip.
- `scripts/verify-dmg.sh`: mount read-only and verify layout, version, signature, and architectures.

```sh
swift test
./scripts/build-app.sh
codesign --verify --strict "dist/Mac Usage.app"
```

## Public releases

MIT licensed. Visit [usage.jerrylusato.com](https://usage.jerrylusato.com) for release
availability, downloads, and installation help. See [RELEASING.md](RELEASING.md) for the
tag-based release workflow, Apple signing prerequisites, checksums, and provenance.
