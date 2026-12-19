import SwiftUI

private final class UpdatePopover: ObservableObject {
  @Published var open = false
}

struct UpdateButton: View {
  @ObservedObject var updates: Updates
  @StateObject private var popover = UpdatePopover()

  var body: some View {
    if updates.offer != nil {
      Button {
        popover.open.toggle()
      } label: {
        Label(updates.label, systemImage: "arrow.up.circle.fill")
          .labelStyle(.titleAndIcon)
          .foregroundStyle(Color.accentColor)
      }
      .popover(isPresented: $popover.open) {
        VStack(alignment: .leading, spacing: 12) {
          UpdateActions(updates: updates)
          Button("Close") { popover.open = false }
        }.padding(18).frame(width: 320)
      }
    }
  }
}

struct UpdateActions: View {
  @ObservedObject var updates: Updates

  var body: some View {
    if let offer = updates.offer {
      let size = ByteCountFormatter.string(
        fromByteCount: Int64(clamping: offer.size), countStyle: .file)
      Text("Mac Usage \(offer.version) · \(size)").font(.headline)
      if !offer.notes.isEmpty {
        Text(verbatim: offer.notes).fixedSize(horizontal: false, vertical: true)
      }
      if let error = updates.error { Text(error).foregroundStyle(.secondary) }
      switch updates.phase {
      case .idle:
        Text("After download, restart now or install on quit.").font(.caption)
        Button("Update now") { updates.check(download: true) }
      case .checking: Text("Checking…")
      case .downloading(let percent):
        ProgressView(value: Double(percent), total: 100)
        Button("Cancel download") { updates.cancel() }
      case .ready:
        Button("Restart to update") { updates.restart() }
        Button("Cancel update") { updates.cancel() }
      case .extracting, .installing: Text(updates.label)
      }
    }
  }
}

struct SoftwareUpdates: View {
  @ObservedObject var updates: Updates

  var body: some View {
    let info = Bundle.main.infoDictionary ?? [:]
    VStack(alignment: .leading, spacing: 8) {
      Text("Software updates").font(.headline)
      Text(
        "Version \(info["CFBundleShortVersionString"] as? String ?? "") (\(info["CFBundleVersion"] as? String ?? ""))"
      )
      Toggle("Check for updates daily", isOn: $updates.automatic)
      Text("Only software updates use the internet. Usage history stays on this Mac.")
        .font(.caption).foregroundStyle(.secondary)
      HStack {
        Button(updates.phase == .checking ? "Checking…" : "Check for updates") {
          updates.check()
        }.disabled(updates.phase != .idle)
        if let date = updates.checked {
          Text("Last checked \(date, style: .relative) ago").font(.caption)
        }
      }
      if updates.offer != nil {
        UpdateButton(updates: updates)
      } else if let error = updates.error {
        Text(error).font(.caption).foregroundStyle(.secondary)
      } else if updates.checked != nil && updates.phase == .idle {
        Text("You’re up to date").font(.caption)
      }
    }
  }
}
