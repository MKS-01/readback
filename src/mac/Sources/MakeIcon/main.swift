import Foundation
import ReadbackKit

// Writes the iconset build.sh turns into AppIcon.icns.
guard CommandLine.arguments.count == 2 else {
    print("usage: MakeIcon <iconset folder>")
    exit(2)
}
let folder = URL(filePath: CommandLine.arguments[1], directoryHint: .isDirectory)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        guard let png = Wave.appIconPNG(pixels: points * scale) else { exit(1) }
        try png.write(to: folder.appending(path: name))
    }
}
