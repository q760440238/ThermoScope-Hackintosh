import AppKit
import Foundation

let destination = CommandLine.arguments.dropFirst().first ?? "AppIcon.iconset"
let destinationURL = URL(fileURLWithPath: destination)
try? FileManager.default.removeItem(at: destinationURL)
try FileManager.default.createDirectory(at: destinationURL, withIntermediateDirectories: true)

let iconSizes: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for icon in iconSizes {
    let image = NSImage(size: NSSize(width: icon.pixels, height: icon.pixels))
    image.lockFocus()
    drawIcon(size: CGFloat(icon.pixels))
    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:])
    else {
        continue
    }

    try png.write(to: destinationURL.appendingPathComponent(icon.name))
}

private func drawIcon(size: CGFloat) {
    let rect = CGRect(origin: .zero, size: CGSize(width: size, height: size))
    let cornerRadius = size * 0.205

    NSColor(calibratedRed: 0.05, green: 0.08, blue: 0.10, alpha: 1).setFill()
    NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius).fill()

    let background = NSGradient(colors: [
        NSColor(calibratedRed: 0.04, green: 0.36, blue: 0.46, alpha: 1),
        NSColor(calibratedRed: 0.95, green: 0.32, blue: 0.22, alpha: 1)
    ])
    background?.draw(in: NSBezierPath(roundedRect: rect.insetBy(dx: size * 0.06, dy: size * 0.06), xRadius: cornerRadius * 0.8, yRadius: cornerRadius * 0.8), angle: 35)

    let glassRect = CGRect(x: size * 0.19, y: size * 0.18, width: size * 0.62, height: size * 0.64)
    NSColor.white.withAlphaComponent(0.13).setFill()
    NSBezierPath(roundedRect: glassRect, xRadius: size * 0.075, yRadius: size * 0.075).fill()

    let thermometer = NSBezierPath()
    thermometer.lineWidth = size * 0.055
    thermometer.lineCapStyle = .round
    thermometer.move(to: CGPoint(x: size * 0.36, y: size * 0.68))
    thermometer.line(to: CGPoint(x: size * 0.36, y: size * 0.39))
    NSColor.white.withAlphaComponent(0.88).setStroke()
    thermometer.stroke()

    NSColor.white.withAlphaComponent(0.92).setFill()
    NSBezierPath(ovalIn: CGRect(x: size * 0.285, y: size * 0.245, width: size * 0.15, height: size * 0.15)).fill()

    let chart = NSBezierPath()
    chart.lineWidth = size * 0.045
    chart.lineCapStyle = .round
    chart.lineJoinStyle = .round
    chart.move(to: CGPoint(x: size * 0.50, y: size * 0.35))
    chart.line(to: CGPoint(x: size * 0.58, y: size * 0.49))
    chart.line(to: CGPoint(x: size * 0.66, y: size * 0.45))
    chart.line(to: CGPoint(x: size * 0.75, y: size * 0.63))
    NSColor.white.withAlphaComponent(0.88).setStroke()
    chart.stroke()
}
