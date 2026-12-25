# readback for Mac

A menu bar app that lists, plays and deletes your saved reads. While one plays,
the menu bar shows a live wave and the time left; click it for the controls.
Reads are drawn as their title's initials. It works on
`library.db` and the audio files straight from disk, so the server doesn't need
to be running. **Quitting the app stops any readback server**, including one the
CLI is using, which frees the memory its models hold.

Keys: media keys for play/pause and next/previous. In the window: space, ← →
(5 s), ⌘← ⌘→ (read), ⌘F (library), ⌘, (settings), ⌘Q.

```bash
./build.sh                 # → build/Readback.app
open build/Readback.app
swift test                 # library and transcript logic
```

Requires macOS 26. New reads still come from `readback-cli`.

Fonts: IBM Plex Mono and Martian Mono, under the SIL Open Font License
(`Resources/Fonts/`).
