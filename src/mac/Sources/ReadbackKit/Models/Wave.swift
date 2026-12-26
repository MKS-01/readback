import AppKit

/// The one wave behind the artwork, menu bar and app icon. Drawn here because
/// Apple's licence bars SF Symbols from app icons.
public enum Wave {
    private static let heights: [CGFloat] = [14, 30, 52, 34, 68, 42, 58, 26, 14]

    /// The bars, centred in a square of this side.
    public static func bars(side: CGFloat) -> [CGRect] {
        let width = 4.6, gap = 3.6, unit = side / 100
        var x = (100 - width * Double(heights.count) - gap * Double(heights.count - 1)) / 2
        return heights.map { height in
            defer { x += width + gap }
            return CGRect(x: x * unit, y: (100 - height) / 2 * unit, width: width * unit, height: height * unit)
        }
    }

    // Images draw on whichever thread asks, so this stays out of the main-actor target.

    /// For Control Center and the Lock Screen, which crop and round it themselves.
    public static var artwork: NSImage {
        NSImage(size: NSSize(width: 256, height: 256), flipped: false) { rect in
            tile.setFill()
            rect.fill()
            fill(side: rect.width, accent)
            return true
        }
    }

    /// A template, so the menu bar tints it. Cropped closer than the icon to stay legible.
    public static var menuBar: NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
            let side = rect.width * 100 / 74
            let inset = (rect.width - side) / 2
            fill(side: side, .black, offset: inset)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "readback"
        return image
    }

    /// The app icon: the tile on macOS's 824-in-1024 grid.
    public static func appIconPNG(pixels: Int) -> Data? {
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        let side = Double(pixels) * 824 / 1024
        let inset = (Double(pixels) - side) / 2
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        tile.setFill()
        NSBezierPath(roundedRect: NSRect(x: inset, y: inset, width: side, height: side),
                     xRadius: side * 0.225, yRadius: side * 0.225).fill()
        fill(side: side, accent, offset: inset)
        NSGraphicsContext.restoreGraphicsState()
        return bitmap.representation(using: .png, properties: [:])
    }

    // The theme's raised grey on canvas, and its accent blue.
    private static var tile: NSColor { NSColor(srgbRed: 0x20 / 255, green: 0x20 / 255, blue: 0x22 / 255, alpha: 1) }
    private static var accent: NSColor { NSColor(srgbRed: 0x4D / 255, green: 0xA3 / 255, blue: 0xFF / 255, alpha: 1) }

    /// The wave is symmetric top to bottom, so flipped and unflipped contexts agree.
    private static func fill(side: CGFloat, _ color: NSColor, offset: CGFloat = 0) {
        color.setFill()
        for bar in bars(side: side) {
            NSBezierPath(roundedRect: bar.offsetBy(dx: offset, dy: offset),
                         xRadius: bar.width / 2, yRadius: bar.width / 2).fill()
        }
    }
}
