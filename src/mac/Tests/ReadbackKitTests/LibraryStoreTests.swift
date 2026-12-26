import Foundation
import SQLite3
import Testing
@testable import ReadbackKit

/// A throwaway library with the server's schema.
private func makeLibrary(_ rows: String = "") throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: "rb-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var db: OpaquePointer?
    defer { sqlite3_close(db) }
    try #require(sqlite3_open(folder.appending(path: "library.db").path(), &db) == SQLITE_OK)
    let schema = """
        CREATE TABLE reads (id TEXT, title TEXT, summary TEXT, excerpt TEXT, source_url TEXT,
          mode TEXT, voice TEXT, duration_sec REAL, word_count INTEGER, audio_filename TEXT,
          audio_path TEXT, created_at TEXT, llm_model TEXT, recipe TEXT);
        \(rows)
        """
    try #require(sqlite3_exec(db, schema, nil, nil, nil) == SQLITE_OK)
    return folder
}

private func row(_ id: String, _ title: String, _ created: String) -> String {
    """
    INSERT INTO reads VALUES ('\(id)','\(title)',NULL,'about \(id)','https://www.example.com/\(id)',
      'full','v',75,10,'\(id).wav','/gone/\(id).wav','\(created)','','');
    """
}

@Test func readsNewestFirstAndFallsBackToTheLibraryAudioFolder() throws {
    let folder = try makeLibrary(row("alpha", "Alpha", "2026-09-01T10:00:00+00:00")
        + row("bravo", "Bravo", "2026-12-22T23:30:00+00:00"))
    let audio = folder.appending(path: "audio")
    try FileManager.default.createDirectory(at: audio, withIntermediateDirectories: true)
    try Data().write(to: audio.appending(path: "bravo.wav"))
    let reads = try LibraryStore(folder: folder).reads()
    // Neither copy of alpha exists, so the stored path is kept.
    #expect(reads[1].audioURL.path() == "/gone/alpha.wav")
    #expect(reads.map(\.id) == ["bravo", "alpha"])
    #expect(reads[0].source == "example.com")
    #expect(reads[0].day == "Dec 22")
    #expect(reads[0].audioURL.path().hasSuffix("/audio/bravo.wav"))
    #expect(reads.matching("about alpha").map(\.id) == ["alpha"])
}

@Test func selectionSurvivesAReloadOrFallsBackToTheNewest() throws {
    let folder = try makeLibrary(row("alpha", "Alpha", "2026-09-01T10:00:00+00:00")
        + row("bravo", "Bravo", "2026-12-22T23:30:00+00:00"))
    let reads = try LibraryStore(folder: folder).reads()
    #expect(reads.selection(keeping: "alpha")?.id == "alpha")
    #expect(reads.selection(keeping: "deleted")?.id == "bravo")
    #expect([Read]().selection(keeping: "alpha") == nil)
}

@Test func tellsAMissingLibraryFromAnEmptyOne() throws {
    #expect(throws: LibraryError.missing) {
        try LibraryStore(folder: URL(filePath: "/nowhere")).reads()
    }
    #expect(try LibraryStore(folder: makeLibrary()).reads().isEmpty)
}

@Test func deletingRemovesTheRowAndOnlyAudioInsideTheLibrary() throws {
    let outside = FileManager.default.temporaryDirectory.appending(path: "rb-keep-\(UUID().uuidString).wav")
    try Data("x".utf8).write(to: outside)
    let folder = try makeLibrary(row("alpha", "Alpha", "2026-09-01T10:00:00+00:00")
        + row("bravo", "Bravo", "2026-12-22T23:30:00+00:00")
        + "UPDATE reads SET audio_path = '\(outside.path())' WHERE id = 'bravo';")
    let audio = folder.appending(path: "audio")
    try FileManager.default.createDirectory(at: audio, withIntermediateDirectories: true)
    let own = audio.appending(path: "alpha.wav")
    try Data("x".utf8).write(to: own)
    let store = LibraryStore(folder: folder)

    for read in try store.reads() { try store.delete(read) }

    #expect(try store.reads().isEmpty)
    #expect(!FileManager.default.fileExists(atPath: own.path()))
    #expect(FileManager.default.fileExists(atPath: outside.path()))
}
