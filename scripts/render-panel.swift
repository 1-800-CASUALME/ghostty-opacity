// Renders the menu bar panel for the README: docs/panel-dark.png and
// docs/panel-light.png. Run it with scripts/render-panel.sh.
//
// This is not a screenshot. It draws the app's own SettingsView offscreen,
// with the real controls, on a plain rounded panel that stands in for the
// system's menu bar material. Controls draw in their inactive (grey) colours
// because the offscreen window is never the key window.

import AppKit
import SwiftUI

// Shadows the system call for the render only, so the picture shows the panel
// as it looks once permission is granted, whatever this binary's own TCC state.
func AXIsProcessTrusted() -> Bool { true }

@main
struct RenderPanel {
    static func main() throws {
        let docs = URL(fileURLWithPath: CommandLine.arguments[1])
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)

        // Fixed sample values. Setting them directly never writes the config.
        let config = GhosttyConfig()
        config.opacity = 0.82
        config.blurEnabled = true
        config.blurIntensity = 20

        for (name, appearance) in [("dark", NSAppearance.Name.darkAqua), ("light", .aqua)] {
            let png = try render(SettingsView(config: config), appearance: NSAppearance(named: appearance)!)
            let url = docs.appendingPathComponent("panel-\(name).png")
            try png.write(to: url)
            print("Wrote \(url.path)")
        }
    }

    static func render(_ view: SettingsView, appearance: NSAppearance) throws -> Data {
        let host = NSHostingView(rootView: view)
        host.appearance = appearance
        let size = host.fittingSize
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = appearance
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.3))

        let scale: CGFloat = 2
        let content = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )!
        content.size = size
        host.cacheDisplay(in: host.bounds, to: content)

        // Panel plate with a soft shadow, on a transparent canvas.
        let margin: CGFloat = 28
        let canvasSize = NSSize(width: size.width + margin * 2, height: size.height + margin * 2)
        let canvas = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(canvasSize.width * scale), pixelsHigh: Int(canvasSize.height * scale),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )!
        canvas.size = canvasSize

        let dark = appearance.name == .darkAqua
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: canvas)
        let plateRect = NSRect(x: margin, y: margin, width: size.width, height: size.height)
        let plate = NSBezierPath(roundedRect: plateRect, xRadius: 14, yRadius: 14)

        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(dark ? 0.45 : 0.18)
        shadow.shadowBlurRadius = 18
        shadow.shadowOffset = NSSize(width: 0, height: -6)
        NSGraphicsContext.saveGraphicsState()
        shadow.set()
        (dark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.97, alpha: 1)).setFill()
        plate.fill()
        NSGraphicsContext.restoreGraphicsState()

        (dark ? NSColor.white.withAlphaComponent(0.10) : NSColor.black.withAlphaComponent(0.10)).setStroke()
        plate.lineWidth = 1
        plate.stroke()

        // Plain draw(in:) copies alpha and would punch through the plate.
        content.draw(in: plateRect, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: false, hints: nil)
        NSGraphicsContext.restoreGraphicsState()

        guard let png = canvas.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "render-panel", code: 1)
        }
        return png
    }
}
