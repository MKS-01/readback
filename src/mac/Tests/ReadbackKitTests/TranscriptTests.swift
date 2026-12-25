import Testing
@testable import ReadbackKit

@Test func transcriptTimingFollowsWordLength() {
    let transcript = Transcript("aa aaaaaa\n\naa")
    #expect(transcript.paragraphs == [["aa", "aaaaaa"], ["aa"]])
    #expect(transcript.spoken(elapsed: 0, duration: 10) == 0)
    #expect(transcript.spoken(elapsed: 2, duration: 10) == 1)
    #expect(transcript.spoken(elapsed: 7.9, duration: 10) == 1)
    #expect(transcript.spoken(elapsed: 10, duration: 10) == 3)
}

@Test func wrapsLongParagraphsSoScrollingCanFollow() {
    let lines = Transcript("aaa bbb ccc ddd\neee").lines(columns: 7)
    #expect(lines.map { $0.map(\.words) } == [[["aaa", "bbb"], ["ccc", "ddd"]], [["eee"]]])
    #expect(lines.joined().map(\.id) == [0, 2, 4])
}
