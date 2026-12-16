import AppKit

// Finder places the real app and Applications icons over this artwork.
let artwork = NSImage(contentsOfFile: CommandLine.arguments[1])!
let directory = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let canvas = NSRect(x: 0, y: 0, width: 680, height: 380)
let ink = NSColor(srgbRed: 0.22, green: 0.11, blue: 0.32, alpha: 1)
let cream = NSColor(srgbRed: 1, green: 0.95, blue: 0.87, alpha: 1)
let plum = NSColor(srgbRed: 0.45, green: 0.26, blue: 0.59, alpha: 1)

func drawArtwork() {
    NSColor(srgbRed: 0.98, green: 0.97, blue: 0.99, alpha: 1).setFill()
    canvas.fill()

    let header = NSRect(x: 0, y: 225, width: canvas.width, height: 155)
    cream.setFill()
    header.fill()
    let width = header.height * artwork.size.width / artwork.size.height
    let left = header.width - width
    artwork.draw(in: NSRect(x: left, y: header.minY, width: width, height: header.height))
    NSGradient(starting: cream, ending: cream.withAlphaComponent(0))!
        .draw(in: NSRect(x: left - 1, y: header.minY, width: 26, height: header.height), angle: 0)

    let serif = NSFont.systemFont(ofSize: 36, weight: .bold).fontDescriptor.withDesign(.serif)!
    ("Daily Reader" as NSString).draw(at: NSPoint(x: 38, y: 299), withAttributes: [
        .font: NSFont(descriptor: serif, size: 36)!, .foregroundColor: ink
    ])
    ("Drag the app into Applications." as NSString).draw(at: NSPoint(x: 40, y: 267), withAttributes: [
        .font: NSFont.systemFont(ofSize: 16, weight: .medium), .foregroundColor: ink
    ])

    // Finder's icon centers are 245 points down from the top of the window.
    let arrow = NSBezierPath()
    arrow.lineWidth = 5
    arrow.lineJoinStyle = .round
    arrow.lineCapStyle = .round
    arrow.move(to: NSPoint(x: 308, y: 135))
    arrow.line(to: NSPoint(x: 372, y: 135))
    arrow.move(to: NSPoint(x: 356, y: 151))
    arrow.line(to: NSPoint(x: 372, y: 135))
    arrow.line(to: NSPoint(x: 356, y: 119))
    plum.setStroke()
    arrow.stroke()

    let footer = "macOS 14 or later   ·   Apple silicon and Intel" as NSString
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 13), .foregroundColor: ink.withAlphaComponent(0.76)
    ]
    footer.draw(at: NSPoint(x: canvas.midX - footer.size(withAttributes: attributes).width / 2, y: 18),
                withAttributes: attributes)
}

for scale in [1, 2] {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(canvas.width) * scale,
        pixelsHigh: Int(canvas.height) * scale, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    bitmap.size = canvas.size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current?.imageInterpolation = .high
    drawArtwork()
    NSGraphicsContext.restoreGraphicsState()
    let file = directory.appendingPathComponent(scale == 1 ? "background.png" : "background@2x.png")
    try bitmap.representation(using: .png, properties: [:])!.write(to: file)
}
