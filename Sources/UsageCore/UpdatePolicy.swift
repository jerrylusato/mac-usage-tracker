import Foundation

public struct UpdateOffer: Codable, Equatable {
  public let build: Int
  public let version: String
  public let size: UInt64
  public let notes: String

  public init?(
    installed: Int, build: String, version: String, size: UInt64, notes: String, url: URL?
  ) {
    guard let number = Int(build), number > installed, size > 0,
      version.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression) != nil,
      url?.absoluteString
        == "https://github.com/jerrylusato/mac-usage-tracker/releases/download/v\(version)/mac-usage-\(version)-universal.dmg"
    else { return nil }
    self.build = number
    self.version = version
    self.size = size
    self.notes = notes
  }

  public static func checkDue(lastAttempt: Date?, now: Date) -> Bool {
    guard let lastAttempt else { return true }
    let elapsed = now.timeIntervalSince(lastAttempt)
    return elapsed < 0 || elapsed >= 86400
  }
}
