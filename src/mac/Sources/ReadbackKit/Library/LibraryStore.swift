import Foundation
import SQLite3

public enum LibraryError: Error, Equatable {
    /// No `library.db` in the folder.
    case missing
    case unreadable(String)
}

/// The server's library on disk. Listing is read-only; deleting mirrors the
/// server's own delete, so it works with the server off.
public struct LibraryStore: Sendable {
    public let folder: URL

    public init(folder: URL) { self.folder = folder }

    /// Removes the row, then the audio if it sits inside this library.
    public func delete(_ read: Read) throws(LibraryError) {
        let path = folder.appending(path: "library.db").path(percentEncoded: false)
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK else {
            throw .unreadable(String(cString: sqlite3_errmsg(db)))
        }
        sqlite3_busy_timeout(db, 500)

        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        guard sqlite3_prepare_v2(db, "DELETE FROM reads WHERE id = ?", -1, &statement, nil) == SQLITE_OK,
              sqlite3_bind_text(statement, 1, read.id, -1, transient) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_DONE
        else { throw .unreadable(String(cString: sqlite3_errmsg(db))) }

        // A copied library can point at the original's files; leave those alone.
        if owns(read.audioURL), FileManager.default.fileExists(atPath: read.audioURL.path(percentEncoded: false)) {
            do {
                try FileManager.default.removeItem(at: read.audioURL)
            } catch {
                throw .unreadable("\(error.localizedDescription)")
            }
        }
    }

    private func owns(_ audio: URL) -> Bool {
        let inside = folder.appending(path: "audio").standardizedFileURL.path(percentEncoded: false)
        return audio.standardizedFileURL.deletingLastPathComponent().path(percentEncoded: false)
            .trimmingSuffix("/") == inside.trimmingSuffix("/")
    }

    public func reads() throws(LibraryError) -> [Read] {
        let path = folder.appending(path: "library.db").path(percentEncoded: false)
        guard FileManager.default.fileExists(atPath: path) else { throw .missing }

        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            throw .unreadable(String(cString: sqlite3_errmsg(db)))
        }
        // The server may be writing a new row.
        sqlite3_busy_timeout(db, 500)

        let sql = """
            SELECT id, title, summary, excerpt, source_url, mode, duration_sec,
                   created_at, audio_path, audio_filename
            FROM reads ORDER BY created_at DESC
            """
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw .unreadable(String(cString: sqlite3_errmsg(db)))
        }

        func text(_ column: Int32) -> String? {
            sqlite3_column_text(statement, column).map { String(cString: $0) }
        }

        var reads: [Read] = []
        var step = sqlite3_step(statement)
        while step == SQLITE_ROW {
            // The chosen folder wins: a copied library keeps the old absolute paths.
            var audio = folder.appending(path: "audio").appending(path: text(9) ?? "")
            if !FileManager.default.fileExists(atPath: audio.path(percentEncoded: false)) {
                audio = URL(filePath: text(8) ?? "")
            }
            reads.append(Read(
                id: text(0) ?? "", title: text(1) ?? "", summary: text(2), excerpt: text(3) ?? "",
                sourceURL: text(4) ?? "", mode: text(5) ?? "", duration: sqlite3_column_double(statement, 6),
                createdAt: text(7) ?? "", audioURL: audio))
            step = sqlite3_step(statement)
        }
        guard step == SQLITE_DONE else { throw .unreadable(String(cString: sqlite3_errmsg(db))) }
        return reads
    }
}

extension String {
    fileprivate func trimmingSuffix(_ suffix: String) -> String {
        hasSuffix(suffix) ? String(dropLast(suffix.count)) : self
    }
}

extension [Read] {
    /// The read to keep selected after a reload: the same one if it survived,
    /// otherwise the newest.
    public func selection(keeping id: String?) -> Read? {
        first { $0.id == id } ?? first
    }

    public func matching(_ query: String) -> [Read] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return self }
        return filter { read in
            [read.title, read.summary ?? "", read.excerpt, read.sourceURL]
                .contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }
}
