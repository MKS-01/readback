import Testing
@testable import ReadbackKit

@Test func initialsSkipFillerWords() {
    #expect(Artwork(title: "A low-carbon computing platform").initials == "LC")
    #expect(Artwork(title: "How WhatsApp upgraded").initials == "WU")
    #expect(Artwork(title: "The").initials == "T")
    #expect(Artwork(title: "…").initials == "?")
}

/// Regression: MediaPlayer drawing the artwork off the main thread trapped.
@Test func artworkDrawsOffTheMainThread() async {
    let image = Artwork(title: "Alpha Bravo").image
    let bytes = await Task.detached { image.tiffRepresentation?.count ?? 0 }.value
    #expect(bytes > 0)
}
