import AVFoundation

/// Loudest sample per bar, scaled so the tallest bar is 1. Empty if unreadable.
/// Reads in small blocks: a long read is hundreds of megabytes if loaded whole.
public func waveform(of url: URL, bars: Int) -> [Float] {
    guard bars > 0,
          let file = try? AVAudioFile(forReading: url), file.length > 0,
          let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 32_768)
    else { return [] }
    let size = max(1, Int(file.length) / bars)
    var peaks = [Float](repeating: 0, count: bars)
    var position = 0
    while file.framePosition < file.length, !Task.isCancelled {
        guard (try? file.read(into: buffer)) != nil, buffer.frameLength > 0,
              let samples = buffer.floatChannelData?[0] else { break }
        for index in 0..<Int(buffer.frameLength) {
            let bar = min(bars - 1, (position + index) / size)
            peaks[bar] = max(peaks[bar], abs(samples[index]))
        }
        position += Int(buffer.frameLength)
    }
    if let top = peaks.max(), top > 0 { peaks = peaks.map { $0 / top } }
    return peaks
}
