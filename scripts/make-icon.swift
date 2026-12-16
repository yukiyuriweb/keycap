// Draws the 1024x1024 app icon for Keycap. Usage: swift scripts/make-icon.swift <out.png>
import AppKit

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
    // macOS icon grid: 824pt rounded square on 1024 canvas
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.32)
    shadow.shadowBlurRadius = 24
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    NSColor.black.setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Deep slate-indigo gradient
    NSGradient(colors: [
        NSColor(red: 0.24, green: 0.30, blue: 0.42, alpha: 1),
        NSColor(red: 0.12, green: 0.15, blue: 0.23, alpha: 1),
    ])!.draw(in: shape, angle: -90)

    // Keycap base (recessed skirt)
    let keyBaseRect = NSRect(x: 212, y: 218, width: 600, height: 576)
    let keyBase = NSBezierPath(roundedRect: keyBaseRect, xRadius: 112, yRadius: 112)
    NSGraphicsContext.saveGraphicsState()
    let keyShadow = NSShadow()
    keyShadow.shadowColor = NSColor.black.withAlphaComponent(0.40)
    keyShadow.shadowBlurRadius = 26
    keyShadow.shadowOffset = NSSize(width: 0, height: -14)
    keyShadow.set()
    NSColor(red: 0.72, green: 0.76, blue: 0.83, alpha: 1).setFill()
    keyBase.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Keycap top face
    let keyTopRect = NSRect(x: 242, y: 274, width: 540, height: 500)
    let keyTop = NSBezierPath(roundedRect: keyTopRect, xRadius: 92, yRadius: 92)
    NSGradient(colors: [
        NSColor(red: 0.99, green: 0.99, blue: 1.00, alpha: 1),
        NSColor(red: 0.88, green: 0.91, blue: 0.95, alpha: 1),
    ])!.draw(in: keyTop, angle: -90)

    // Left arrow glyph centered on the keycap top
    let arrow = NSBezierPath()
    arrow.lineWidth = 46
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round

    let cy: CGFloat = 524
    arrow.move(to: NSPoint(x: 636, y: cy))
    arrow.line(to: NSPoint(x: 388, y: cy))
    arrow.move(to: NSPoint(x: 490, y: cy + 102))
    arrow.line(to: NSPoint(x: 388, y: cy))
    arrow.line(to: NSPoint(x: 490, y: cy - 102))

    NSColor(red: 0.16, green: 0.21, blue: 0.31, alpha: 1).setStroke()
    arrow.stroke()

    return true
}

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size),
    pixelsHigh: Int(size),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
image.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
