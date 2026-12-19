import AppKit
import SwiftUI

enum Brand {
  static let forest = Color(red: 7 / 255, green: 70 / 255, blue: 56 / 255)
  static let mint = Color(red: 121 / 255, green: 230 / 255, blue: 196 / 255)
  static let teal = Color(red: 22 / 255, green: 130 / 255, blue: 103 / 255)

  @MainActor
  static let menuIcon: NSImage? = {
    guard let url = Bundle.main.url(forResource: "UsageTemplate", withExtension: "svg"),
      let icon = NSImage(contentsOf: url)
    else { return nil }
    icon.size = NSSize(width: 19, height: 19)
    icon.isTemplate = true
    return icon
  }()
}

struct UsageAccent: ViewModifier {
  @Environment(\.colorScheme) private var scheme

  func body(content: Content) -> some View {
    content.tint(scheme == .dark ? Brand.mint : Brand.forest)
  }
}
