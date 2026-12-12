import AppKit

// Editable vector artwork, rendered at every macOS icon size without external dependencies.
func color(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xff) / 255,
        green: CGFloat((hex >> 8) & 0xff) / 255,
        blue: CGFloat(hex & 0xff) / 255,
        alpha: alpha
    )
}

func rounded(_ rect: NSRect, radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
}

func gradient(_ top: UInt32, _ bottom: UInt32, in path: NSBezierPath) {
    NSGradient(starting: color(bottom), ending: color(top))!.draw(in: path, angle: 90)
}

func shadowed(_ path: NSBezierPath, color shadowColor: NSColor, blur: CGFloat, offset: CGFloat) {
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = shadowColor
    shadow.shadowBlurRadius = blur
    shadow.shadowOffset = NSSize(width: 0, height: offset)
    shadow.set()
    NSColor.black.setFill()
    path.fill()
    NSGraphicsContext.restoreGraphicsState()
}

func drawIcon() {
    let baseRect = NSRect(x: 100, y: 100, width: 824, height: 824)
    let base = rounded(baseRect, radius: 186)
    shadowed(base, color: color(0x121039, alpha: 0.32), blur: 30, offset: -18)
    gradient(0x626DE2, 0x31246E, in: base)

    NSGraphicsContext.saveGraphicsState()
    base.addClip()
    NSGradient(starting: color(0x9EBAFF, alpha: 0.65), ending: color(0x8399FF, alpha: 0))!
        .draw(
            in: NSRect(x: -350, y: -180, width: 1500, height: 1500),
            relativeCenterPosition: NSPoint(x: -0.35, y: 0.45)
        )
    NSGradient(starting: color(0xB47CF1, alpha: 0.48), ending: color(0xB47CF1, alpha: 0))!
        .draw(
            in: NSRect(x: -100, y: -500, width: 1500, height: 1500),
            relativeCenterPosition: NSPoint(x: 0.25, y: -0.2)
        )
    NSGraphicsContext.restoreGraphicsState()

    color(0xE3E8FF, alpha: 0.38).setStroke()
    let rim = rounded(baseRect.insetBy(dx: 2, dy: 2), radius: 184)
    rim.lineWidth = 3
    rim.stroke()

    color(0xF4F3FF, alpha: 0.11).setStroke()
    let inset = rounded(baseRect.insetBy(dx: 18, dy: 18), radius: 170)
    inset.lineWidth = 1.5
    inset.stroke()

    let palettes: [(UInt32, UInt32)] = [
        (0x8AD9FF, 0x3286E8), (0xE0BBFF, 0xAA72E1), (0xFFAFA5, 0xE66C7C),
        (0xA0ECE7, 0x49B4BC), (0xFFFFFF, 0xE7E8F5), (0xFFE0A0, 0xEDAF55),
        (0xBBEECF, 0x61BF9B), (0xFFC5DC, 0xDF84AC), (0xD0DAFF, 0x8D9FE4)
    ]
    let tileSize: CGFloat = 154
    let gap: CGFloat = 40
    let origin: CGFloat = (1024 - (tileSize * 3 + gap * 2)) / 2

    for (index, palette) in palettes.enumerated() {
        let rect = NSRect(
            x: origin + CGFloat(index % 3) * (tileSize + gap),
            y: origin + CGFloat(2 - index / 3) * (tileSize + gap),
            width: tileSize,
            height: tileSize
        )
        let tile = rounded(rect, radius: 36)
        shadowed(tile, color: color(0x140C40, alpha: 0.34), blur: 12, offset: -9)
        gradient(palette.0, palette.1, in: tile)

        color(0xFFFFFF, alpha: 0.55).setStroke()
        let highlight = rounded(rect.insetBy(dx: 1.5, dy: 1.5), radius: 34.5)
        highlight.lineWidth = 2
        highlight.stroke()

        if index == 4 {
            // A miniature classic window links Launchpad to the traffic-light feature.
            let dotY = rect.maxY - 34
            for (dotIndex, hex) in [UInt32(0xFF655C), 0xF7BF4F, 0x54C981].enumerated() {
                color(hex).setFill()
                NSBezierPath(ovalIn: NSRect(
                    x: rect.minX + 27 + CGFloat(dotIndex) * 26,
                    y: dotY - 8,
                    width: 16,
                    height: 16
                )).fill()
            }
            color(0x79779A, alpha: 0.18).setFill()
            rounded(NSRect(x: rect.minX + 26, y: rect.minY + 58, width: 102, height: 9), radius: 4.5).fill()
            rounded(NSRect(x: rect.minX + 26, y: rect.minY + 36, width: 67, height: 9), radius: 4.5).fill()
        }
    }
}

func render(pixels: Int) throws -> Data {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
        throw NSError(domain: "ClassicMacOS.Icon", code: 1)
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.cgContext.clear(CGRect(x: 0, y: 0, width: pixels, height: pixels))
    let scale = CGFloat(pixels) / 1024
    context.cgContext.scaleBy(x: scale, y: scale)
    drawIcon()
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "ClassicMacOS.Icon", code: 2)
    }
    return data
}

guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: swift scripts/generate_icon.swift <output.iconset> <preview.png>")
}
let iconset = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 2 ? "@2x" : ""
        let filename = "icon_\(size)x\(size)\(suffix).png"
        try render(pixels: size * scale).write(to: iconset.appendingPathComponent(filename))
    }
}
try render(pixels: 1024).write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
