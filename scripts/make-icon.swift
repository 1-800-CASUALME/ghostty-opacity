// Draws the Ghostty Opacity app icon and packs it into Resources/AppIcon.icns.
//
//   swift scripts/make-icon.swift            # writes Resources/AppIcon.icns and docs/icon.png
//
// The picture: a terminal window made of tinted glass, sitting over a calm
// "wallpaper" with a sun on it. The window covers the left half of the sun,
// so you see that half through the glass: the same half-and-half idea as the
// menu bar symbol (circle.lefthalf.filled). Flat colours only, no gradients.
//
// Every size is drawn from the vector shapes rather than scaled down from
// 1024 px, and small sizes drop details that would turn into mush.

import AppKit
import CoreGraphics

// MARK: - Palette (sRGB)

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

let wallpaper = rgb(0x2F5D58)      // deep sea green
let sun = rgb(0xE8A444)            // warm amber
let glass = rgb(0x0F1418, 0.54)    // the terminal window: dark, see-through
let glassEdge = rgb(0xFFFFFF, 0.16)
let ink = rgb(0xF4F1EA)            // prompt and window buttons
let dot = rgb(0xF4F1EA, 0.38)

// MARK: - Geometry (1024 pt canvas, y grows downwards)

/// Apple's macOS icon grid: an 824 pt rounded square centred on a 1024 pt canvas.
let body = CGRect(x: 100, y: 100, width: 824, height: 824)

/// The system icon shape: straight sides, and corners that ease into them
/// (continuous curvature) instead of meeting a circular arc abruptly. Each
/// corner is a quarter superellipse spanning 1.528 x the nominal radius.
func squircle(in rect: CGRect, radius: CGFloat = 185.4, exponent n: Double = 3.3) -> CGPath {
    let e = min(radius * 1.528, rect.width / 2, rect.height / 2)
    // (corner centre, x sign, y sign, sweep from, sweep to), clockwise from the top edge.
    let corners: [(CGPoint, CGFloat, CGFloat, Double, Double)] = [
        (CGPoint(x: rect.maxX - e, y: rect.minY + e), 1, -1, .pi / 2, 0),
        (CGPoint(x: rect.maxX - e, y: rect.maxY - e), 1, 1, 0, .pi / 2),
        (CGPoint(x: rect.minX + e, y: rect.maxY - e), -1, 1, .pi / 2, 0),
        (CGPoint(x: rect.minX + e, y: rect.minY + e), -1, -1, 0, .pi / 2),
    ]
    let path = CGMutablePath()
    let steps = 90
    for (centre, sx, sy, from, to) in corners {
        for i in 0...steps {
            let t = from + (to - from) * Double(i) / Double(steps)
            let dx = e * CGFloat(pow(max(0, cos(t)), 2 / n))
            let dy = e * CGFloat(pow(max(0, sin(t)), 2 / n))
            let p = CGPoint(x: centre.x + sx * dx, y: centre.y + sy * dy)
            if path.isEmpty { path.move(to: p) } else { path.addLine(to: p) }
        }
    }
    path.closeSubpath()
    return path
}

let sunCentre = CGPoint(x: 640, y: 402)
let sunRadius: CGFloat = 196
let window = CGRect(x: 214, y: 318, width: 426, height: 446)   // right edge = sun's centre
let windowRadius: CGFloat = 46

// MARK: - Drawing

func drawIcon(pixels: Int) -> CGImage {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    let scale = CGFloat(pixels) / 1024
    // Flip so the drawing code can use top-left coordinates.
    ctx.translateBy(x: 0, y: CGFloat(pixels))
    ctx.scaleBy(x: scale, y: -scale)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    let shape = squircle(in: body)

    // Drop shadow under the body, as on the system icon grid.
    ctx.saveGState()
    // Shadow offsets and blur are in device pixels, so scale them by hand.
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * scale), blur: 22 * scale, color: rgb(0x000000, 0.30))
    ctx.addPath(shape)
    ctx.setFillColor(wallpaper)
    ctx.fillPath()
    ctx.restoreGState()

    // Everything else is clipped to the body.
    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()

    // The sun.
    ctx.setFillColor(sun)
    ctx.fillEllipse(in: CGRect(
        x: sunCentre.x - sunRadius, y: sunCentre.y - sunRadius,
        width: sunRadius * 2, height: sunRadius * 2
    ))

    // The terminal window: tinted glass over the wallpaper and the sun.
    let windowPath = CGPath(
        roundedRect: window, cornerWidth: windowRadius, cornerHeight: windowRadius, transform: nil
    )
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6 * scale), blur: 18 * scale, color: rgb(0x000000, 0.22))
    ctx.addPath(windowPath)
    ctx.setFillColor(glass)
    ctx.fillPath()
    ctx.restoreGState()

    if pixels >= 64 {
        // A hairline edge so the glass reads as a pane, not a shadow.
        ctx.addPath(CGPath(
            roundedRect: window.insetBy(dx: 2, dy: 2),
            cornerWidth: windowRadius - 2, cornerHeight: windowRadius - 2, transform: nil
        ))
        ctx.setStrokeColor(glassEdge)
        ctx.setLineWidth(4)
        ctx.strokePath()

        // Three window buttons, drawn quietly in one colour.
        ctx.setFillColor(dot)
        for i in 0..<3 {
            let d: CGFloat = 28
            ctx.fillEllipse(in: CGRect(x: window.minX + 44 + CGFloat(i) * 46, y: window.minY + 40, width: d, height: d))
        }
    }

    // The prompt: ">_". Thicker strokes at small sizes so it survives.
    let stroke: CGFloat = pixels >= 128 ? 40 : (pixels >= 32 ? 56 : 0)
    if stroke > 0 {
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(stroke)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        let left = window.minX + 78
        let mid = window.maxY - 150
        ctx.move(to: CGPoint(x: left, y: mid - 62))
        ctx.addLine(to: CGPoint(x: left + 66, y: mid))
        ctx.addLine(to: CGPoint(x: left, y: mid + 62))
        ctx.strokePath()

        ctx.move(to: CGPoint(x: left + 128, y: mid + 62))
        ctx.addLine(to: CGPoint(x: left + 212, y: mid + 62))
        ctx.strokePath()
    }

    ctx.restoreGState()
    return ctx.makeImage()!
}

func writePNG(_ image: CGImage, to url: URL) throws {
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "make-icon", code: 1, userInfo: [NSLocalizedDescriptionKey: "PNG encode failed"])
    }
    try data.write(to: url)
}

// MARK: - Main

let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let fm = FileManager.default
let iconset = fm.temporaryDirectory.appendingPathComponent("AppIcon-\(getpid()).iconset")
try? fm.removeItem(at: iconset)
try fm.createDirectory(at: iconset, withIntermediateDirectories: true)

// iconutil wants exactly these names.
let entries: [(name: String, pixels: Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
]
for entry in entries {
    try writePNG(drawIcon(pixels: entry.pixels), to: iconset.appendingPathComponent("\(entry.name).png"))
}

let resources = repo.appendingPathComponent("Resources")
try fm.createDirectory(at: resources, withIntermediateDirectories: true)
let icns = resources.appendingPathComponent("AppIcon.icns")

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", icns.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else {
    FileHandle.standardError.write("iconutil failed\n".data(using: .utf8)!)
    exit(1)
}

// A 512 px copy for the README.
let docs = repo.appendingPathComponent("docs")
try fm.createDirectory(at: docs, withIntermediateDirectories: true)
try writePNG(drawIcon(pixels: 512), to: docs.appendingPathComponent("icon.png"))

try? fm.removeItem(at: iconset)
print("Wrote \(icns.path)")
print("Wrote \(docs.appendingPathComponent("icon.png").path)")
