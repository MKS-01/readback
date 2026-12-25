import Foundation

/// Turns what was pasted or dropped into something the server can read:
/// a web link, a photo of a page, or a folder of them.
public enum LinkInput {
    private static let images: Set<String> = ["png", "jpg", "jpeg", "heic", "tif", "tiff", "bmp", "webp"]

    public static func source(from url: URL) -> String? {
        if url.isFileURL { return file(url) }
        guard ["http", "https"].contains(url.scheme?.lowercased()), url.host()?.isEmpty == false else { return nil }
        return url.absoluteString
    }

    public static func source(from text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("/") || text.hasPrefix("~") {
            return file(URL(filePath: (text as NSString).expandingTildeInPath))
        }
        guard !text.contains(where: \.isWhitespace), let url = URL(string: text) else { return nil }
        return source(from: url)
    }

    private static func file(_ url: URL) -> String? {
        var isFolder: ObjCBool = false
        let path = url.path(percentEncoded: false)
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder),
              isFolder.boolValue || images.contains(url.pathExtension.lowercased()) else { return nil }
        return path
    }

    /// A short name for a source that has no title yet.
    public static func name(of source: String) -> String {
        guard let url = URL(string: source), let host = url.host() else {
            return URL(filePath: source).lastPathComponent
        }
        let last = url.lastPathComponent
        return last.isEmpty || last == "/" ? host : last.replacing("-", with: " ")
    }
}
