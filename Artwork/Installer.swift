import AppKit

// Finder positions the real app and Applications icons over this artwork.
let canvas = NSSize(width: 600, height: 380)
let forest = NSColor(srgbRed: 7 / 255, green: 70 / 255, blue: 56 / 255, alpha: 1)
let mint = NSColor(srgbRed: 121 / 255, green: 230 / 255, blue: 196 / 255, alpha: 1)
let ivory = NSColor(srgbRed: 1, green: 250 / 255, blue: 240 / 255, alpha: 1)

func drawCentered(_ label: NSAttributedString, y: CGFloat) {
  let size = label.size()
  label.draw(
    at: NSPoint(x: (canvas.width - size.width) / 2, y: canvas.height - y - size.height / 2))
}

func drawArtwork() {
  ivory.setFill()
  NSRect(origin: .zero, size: canvas).fill()

  // Rounded chart bars frame the footer, outside Finder's label area.
  for (index, height) in [118, 85, 99, 68, 77, 54, 43].enumerated() {
    let x = CGFloat(index * 23) - 6
    mint.withAlphaComponent(0.44 - CGFloat(index) * 0.05).setFill()
    for left in [x, canvas.width - x - 16] {
      let bar = NSRect(x: left, y: -8, width: 16, height: CGFloat(height + 8))
      NSBezierPath(roundedRect: bar, xRadius: 8, yRadius: 8).fill()
    }
  }

  let instruction = NSMutableAttributedString()
  let parts: [(String, NSFont.Weight)] = [
    ("Drag ", .regular), ("Mac Usage", .bold), (" to ", .regular),
    ("Applications", .bold), (".", .regular),
  ]
  for (part, weight) in parts {
    instruction.append(
      NSAttributedString(
        string: part,
        attributes: [
          .font: NSFont.systemFont(ofSize: 25, weight: weight),
          .foregroundColor: forest,
        ]))
  }
  drawCentered(instruction, y: 56)
  let tagline = NSAttributedString(
    string: "Your time. Your devices. Your data.",
    attributes: [
      .font: NSFont.systemFont(ofSize: 14, weight: .medium),
      .foregroundColor: forest.withAlphaComponent(0.8),
    ])
  drawCentered(tagline, y: 298)

  let y = canvas.height - 168
  let arrow = NSBezierPath()
  arrow.lineWidth = 5
  arrow.lineCapStyle = .round
  arrow.lineJoinStyle = .round
  arrow.move(to: NSPoint(x: 266, y: y))
  arrow.line(to: NSPoint(x: 334, y: y))
  arrow.move(to: NSPoint(x: 319, y: y + 15))
  arrow.line(to: NSPoint(x: 334, y: y))
  arrow.line(to: NSPoint(x: 319, y: y - 15))
  forest.setStroke()
  arrow.stroke()
}

for scale in [1, 2] {
  guard
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: Int(canvas.width) * scale,
      pixelsHigh: Int(canvas.height) * scale, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap)
  else {
    fatalError("Could not create the installer canvas")
  }
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = context
  context.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
  drawArtwork()
  NSGraphicsContext.restoreGraphicsState()

  bitmap.size = canvas
  guard let data = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Could not encode the installer artwork")
  }
  let filename = scale == 1 ? "Installer.png" : "Installer@2x.png"
  try data.write(
    to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(filename))
}
