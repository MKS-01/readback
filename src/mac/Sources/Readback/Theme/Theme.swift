import SwiftUI

/// mks-brew colours, the Mac app's exception to Ghost.
enum Theme {
    static let canvas = Color(red: 0x13 / 255, green: 0x13 / 255, blue: 0x15 / 255)
    static let text = Color(red: 0xED / 255, green: 0xED / 255, blue: 0xEF / 255)
    static let dim = Color(red: 0x9A / 255, green: 0x9A / 255, blue: 0xA4 / 255)
    static let rail = Color(red: 0x5A / 255, green: 0x5A / 255, blue: 0x62 / 255)
    static let accent = Color(red: 0x4D / 255, green: 0xA3 / 255, blue: 0xFF / 255)
    static let hairline = Color.white.opacity(0.09)
    static let raised = Color.white.opacity(0.055)
    static let error = Color(red: 1, green: 0x5D / 255, blue: 0x5D / 255)
    static let sheen = Color.white.opacity(0.07)
    static let topEdge = Color.white.opacity(0.16)

    static let radius: CGFloat = 8
    static let inset: CGFloat = 16
    static let press = easeOut(0.12)
    static let scroll = easeOut(0.28)

    private static func easeOut(_ duration: Double) -> Animation {
        .timingCurve(0.23, 1, 0.32, 1, duration: duration)
    }

    static let windowSize = CGSize(width: 360, height: 560)

    static func mono(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "IBMPlexMono-SemiBold" : "IBMPlexMono-Regular", fixedSize: size)
    }

    static let wordmark = Font.custom("Martian Mono", fixedSize: 13).weight(.bold)

    /// Slider 0 is solid, 0.5 frosted (default), 1 clear.
    static func canvasOpacity(glass: Double) -> Double { 1 - glass * 0.36 }
}
