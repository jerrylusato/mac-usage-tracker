import Foundation
import Sparkle
import SwiftUI
import UsageCore

// Sparkle owns verification, staging and replacement. Only explicit button actions
// can advance from discovery to downloading, or from staging to relaunch.
@MainActor
final class Updates: NSObject, ObservableObject, SPUUserDriver {
  enum Phase: Equatable {
    case idle, checking
    case downloading(Int)
    case extracting, ready, installing
  }

  @Published private(set) var phase = Phase.idle
  @Published private(set) var error: String?
  @Published private(set) var checked = UserDefaults.standard.object(forKey: "checked") as? Date
  @Published private(set) var offer: UpdateOffer? {
    didSet { defaults.set(offer.flatMap { try? JSONEncoder().encode($0) }, forKey: "offer") }
  }
  @Published var automatic =
    UserDefaults.standard.object(forKey: "automaticChecks") as? Bool ?? true
  {
    didSet {
      defaults.set(automatic, forKey: "automaticChecks")
      checkIfDue()
    }
  }

  private let defaults = UserDefaults.standard
  private let build = Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") ?? 0
  private var updater: SPUUpdater?
  private var requested: UpdateOffer?
  private var cancelAction: (() -> Void)?
  private var installAction: ((SPUUserUpdateChoice) -> Void)?
  private var received: UInt64 = 0
  private var expected: UInt64 = 0
  private var timer: Timer?

  override init() {
    super.init()
    guard Bundle.main.infoDictionary?["SUPublicEDKey"] != nil else {
      error = "This local build has no update signing key."
      return
    }
    if let data = defaults.data(forKey: "offer"),
      let cached = try? JSONDecoder().decode(UpdateOffer.self, from: data), cached.build > build
    {
      offer = cached
    }
    let engine = SPUUpdater(
      hostBundle: .main, applicationBundle: .main, userDriver: self, delegate: nil)
    do {
      try engine.start()
      updater = engine
      timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
        Task { @MainActor in self?.checkIfDue() }
      }
      Task { checkIfDue() }
    } catch {
      self.error = "Updater unavailable. \(error.localizedDescription)"
    }
  }

  var label: String {
    switch phase {
    case .downloading(let percent): return "Downloading \(percent)%"
    case .extracting: return "Preparing…"
    case .ready: return "Restart to update"
    case .installing: return "Installing…"
    default: return "Update"
    }
  }

  private func checkIfDue() {
    guard automatic,
      UpdateOffer.checkDue(lastAttempt: defaults.object(forKey: "attempt") as? Date, now: Date())
    else { return }
    check()
  }

  func check(download: Bool = false) {
    guard let updater, phase == .idle, !updater.sessionInProgress else { return }
    requested = download ? offer : nil
    defaults.set(Date(), forKey: "attempt")
    error = nil
    phase = .checking
    updater.checkForUpdates()
  }

  private func record(_ update: UpdateOffer?) {
    offer = update
    checked = Date()
    defaults.set(checked, forKey: "checked")
  }

  func cancel() {
    if let action = installAction {
      installAction = nil
      action(.skip)
      return
    }
    cancelAction?()
    cancelAction = nil
  }

  func restart() {
    guard let action = installAction else { return }
    installAction = nil
    phase = .installing
    action(.install)
  }

  func show(
    _ request: SPUUpdatePermissionRequest, reply: @escaping (SUUpdatePermissionResponse) -> Void
  ) {
    reply(SUUpdatePermissionResponse(automaticUpdateChecks: false, sendSystemProfile: false))
  }

  func showUserInitiatedUpdateCheck(cancellation: @escaping () -> Void) {
    cancelAction = cancellation
  }

  func showUpdateFound(
    with appcastItem: SUAppcastItem, state: SPUUserUpdateState,
    reply: @escaping (SPUUserUpdateChoice) -> Void
  ) {
    guard appcastItem.signingValidationStatus == .succeeded, !appcastItem.isInformationOnlyUpdate
    else {
      error = "Could not verify the update feed."
      reply(.dismiss)
      return
    }
    let update = UpdateOffer(
      installed: build, build: appcastItem.versionString,
      version: appcastItem.displayVersionString, size: appcastItem.contentLength,
      notes: appcastItem.itemDescription ?? "", url: appcastItem.fileURL)
    record(update)
    // Recheck the signed feed on click. A newly published version needs a fresh choice.
    guard let update, update == requested else {
      phase = .idle
      reply(.dismiss)
      return
    }
    expected = update.size
    received = 0
    phase = .downloading(0)
    reply(.install)
  }

  func showUpdateNotFoundWithError(_ error: Error, acknowledgement: @escaping () -> Void) {
    record(nil)
    phase = .idle
    acknowledgement()
  }

  func showUpdaterError(_ error: Error, acknowledgement: @escaping () -> Void) {
    self.error = error.localizedDescription
    phase = .idle
    acknowledgement()
  }

  // Release notes are embedded in the signed feed, never fetched separately.
  func showUpdateReleaseNotes(with downloadData: SPUDownloadData) {}
  func showUpdateReleaseNotesFailedToDownloadWithError(_ error: Error) {}

  func showDownloadInitiated(cancellation: @escaping () -> Void) {
    cancelAction = cancellation
  }
  func showDownloadDidReceiveExpectedContentLength(_ length: UInt64) {
    if length > 0 { expected = length }
  }
  func showDownloadDidReceiveData(ofLength length: UInt64) {
    received += length
    phase = .downloading(Int(min(100, 100 * Double(received) / Double(max(1, expected)))))
  }
  func showDownloadDidStartExtractingUpdate() {
    cancelAction = nil
    phase = .extracting
  }
  func showExtractionReceivedProgress(_ progress: Double) { phase = .extracting }
  func showReady(toInstallAndRelaunch reply: @escaping (SPUUserUpdateChoice) -> Void) {
    installAction = reply
    phase = .ready
  }
  func showInstallingUpdate(
    withApplicationTerminated applicationTerminated: Bool,
    retryTerminatingApplication: @escaping () -> Void
  ) {
    phase = .installing
  }
  func showUpdateInstalledAndRelaunched(_ relaunched: Bool, acknowledgement: @escaping () -> Void) {
    offer = nil
    acknowledgement()
  }
  func dismissUpdateInstallation() {
    cancelAction = nil
    installAction = nil
    requested = nil
    phase = .idle
  }
}
