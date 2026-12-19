## Mac Usage 1.2.1

Choose **System**, **Light** or **Dark** in **Settings → Appearance**. System follows
macOS by default. This release fixes a delay applying changes to open windows. Both the
dashboard and Settings switch immediately, including when you return to System.
Your choice is saved on this Mac and restored at launch.

Mac Usage tracks foreground application time locally, with daily and weekly reports, history, JSON export, and launch at login.

**Not notarized by Apple — manual approval required.** This universal download supports Apple Silicon and Intel on macOS 13+. It uses an ad-hoc signature, which does not identify the developer to Apple. Apple has not checked this release through its notarization service.

1. Download the DMG, open it, and drag **Mac Usage** into **Applications**.
2. Try opening the app. If macOS blocks it because the developer cannot be verified, open **System Settings → Privacy & Security → Open Anyway**, then confirm. Only proceed if you trust this project and its download. Managed Macs may prevent this exception.
3. Open the app's Settings to enable launch at login and allow report notifications.

Follow [Apple's installation guidance](https://support.apple.com/102445). Do not disable Gatekeeper globally. If macOS reports malware or that the app is damaged, stop and report the problem rather than bypassing that warning.

For the first upgrade from 1.0.0, quit the running copy and replace the app manually. From 1.1.0, review updates in the toolbar, menu bar or Settings. Daily checks can be turned off in Settings. Only updates use the internet. Replacing the app preserves history stored outside the app bundle. Closing the dashboard keeps tracking in the menu bar.

`SHA256SUMS` and `release-manifest.json` accompany the DMG. GitHub build provenance verifies its source and build workflow; it does not replace Apple notarization. Verification commands are in [RELEASING.md](https://github.com/jerrylusato/mac-usage-tracker/blob/main/RELEASING.md).
