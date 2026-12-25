import MediaPlayer
import ReadbackKit

/// The keyboard's play, next and previous keys, AirPods and Control Center.
final class MediaKeys {
    func connect(to model: AppModel) {
        let center = MPRemoteCommandCenter.shared()
        handle(center.togglePlayPauseCommand) { [weak model] in model?.player.toggle() }
        handle(center.playCommand) { [weak model] in model?.player.play() }
        handle(center.pauseCommand) { [weak model] in model?.player.pause() }
        handle(center.nextTrackCommand) { [weak model] in model?.playNext() }
        handle(center.previousTrackCommand) { [weak model] in model?.playPrevious() }
    }

    func show(_ read: Read?, player: Player) {
        let center = MPNowPlayingInfoCenter.default()
        guard let read else {
            center.nowPlayingInfo = nil
            center.playbackState = .stopped
            return
        }
        let image = Artwork(title: read.title).image
        // Called off the main thread, so the closure must not be main-actor bound.
        let artwork = MPMediaItemArtwork(boundsSize: image.size) { @Sendable _ in image }
        center.nowPlayingInfo = [
            MPMediaItemPropertyArtwork: artwork,
            MPMediaItemPropertyTitle: read.title,
            MPMediaItemPropertyArtist: read.source,
            MPMediaItemPropertyPlaybackDuration: player.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player.elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: player.isPlaying ? player.rate : 0,
        ]
        center.playbackState = player.isPlaying ? .playing : .paused
    }

    private func handle(_ command: MPRemoteCommand, _ action: @escaping @MainActor @Sendable () -> Void) {
        // MediaPlayer may call from any thread.
        command.addTarget { @Sendable _ in
            Task { @MainActor in action() }
            return .success
        }
    }
}
