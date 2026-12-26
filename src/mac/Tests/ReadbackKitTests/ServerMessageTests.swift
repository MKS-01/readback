import Foundation
import Testing
@testable import ReadbackKit

@Test func readsTheServersMessagesAndSurvivesBadOnes() {
    #expect(ServerMessage(json: #"{"type":"phase","value":"fetching"}"#) == .phase("fetching"))
    #expect(ServerMessage(json: #"{"type":"progress","done":2,"total":0}"#) == .progress(done: 2, total: 1))
    #expect(ServerMessage(json: #"{"type":"done","audio_url":"/audio/abc.wav"}"#) == .done(audioFile: "abc.wav"))
    #expect(ServerMessage(json: #"{"type":"error","message":"No text"}"#) == .failed("No text"))
    #expect(ServerMessage(json: #"{"type":"done"}"#) == .failed("The server sent no audio."))
    #expect(ServerMessage(json: "not json") == .other)
}

@Test func acceptsLinksAndRefusesEverythingElse() {
    #expect(LinkInput.source(from: "  https://example.com/a-post \n") == "https://example.com/a-post")
    #expect(LinkInput.source(from: "example.com") == nil)
    #expect(LinkInput.source(from: "ftp://example.com/a") == nil)
    #expect(LinkInput.source(from: "https://") == nil)
    #expect(LinkInput.source(from: "read this https://example.com") == nil)
    #expect(LinkInput.source(from: "/no/such/page.png") == nil)
    #expect(LinkInput.source(from: "/etc/hosts") == nil)
    #expect(LinkInput.source(from: "/tmp") == "/tmp")
    // The server can't read HEIF, so it is refused here.
    #expect(LinkInput.source(from: URL(filePath: "/tmp/page.heif")) == nil)
}
