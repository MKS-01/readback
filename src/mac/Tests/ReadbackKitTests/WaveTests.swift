import AppKit
import Testing
@testable import ReadbackKit

/// Regression: MediaPlayer drawing the artwork off the main thread trapped.
@Test func artworkDrawsOffTheMainThread() async {
    let image = Wave.artwork
    let bytes = await Task.detached { image.tiffRepresentation?.count ?? 0 }.value
    #expect(bytes > 0)
}

@Test func appIconHasTheAskedForPixels() throws {
    let png = try #require(Wave.appIconPNG(pixels: 32))
    #expect(NSBitmapImageRep(data: png)?.pixelsWide == 32)
}
