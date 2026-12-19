import CryptoKit
import Foundation

// Catch a mismatched CI secret before shipping an app with the wrong public key.
let environment = ProcessInfo.processInfo.environment
guard let encoded = environment["SPARKLE_PUBLIC_KEY"],
  let bytes = Data(base64Encoded: encoded),
  let signature = Data(base64Encoded: CommandLine.arguments[2])
else { exit(1) }
let key = try Curve25519.Signing.PublicKey(rawRepresentation: bytes)
let file = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
guard key.isValidSignature(signature, for: file) else {
  print("The update signature does not match SPARKLE_PUBLIC_KEY")
  exit(1)
}
