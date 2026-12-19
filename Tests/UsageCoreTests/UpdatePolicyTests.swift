import Foundation
import UsageCore
import XCTest

final class UpdatePolicyTests: XCTestCase {
  func testDailyChecks() {
    let now = Date()
    XCTAssertTrue(UpdateOffer.checkDue(lastAttempt: nil, now: now))
    XCTAssertFalse(UpdateOffer.checkDue(lastAttempt: now.addingTimeInterval(-86399), now: now))
    XCTAssertTrue(UpdateOffer.checkDue(lastAttempt: now.addingTimeInterval(-86400), now: now))
    XCTAssertTrue(UpdateOffer.checkDue(lastAttempt: now.addingTimeInterval(1), now: now))
  }

  func testOnlyNewOwnedReleaseIsOffered() {
    let file =
      "https://github.com/jerrylusato/mac-usage-tracker/releases/download/v1.2.0/mac-usage-1.2.0-universal.dmg"
    func offer(_ build: String, url: String) -> UpdateOffer? {
      UpdateOffer(
        installed: 2, build: build, version: "1.2.0", size: 123, notes: "", url: URL(string: url))
    }
    XCTAssertNotNil(offer("3", url: file))
    XCTAssertNil(offer("1", url: file))
    XCTAssertNil(offer("2", url: file))
    XCTAssertNil(offer("3", url: "https://example.com/installer.dmg"))
  }
}
