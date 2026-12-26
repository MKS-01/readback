# ReadBack for Mac

A menu bar app that lists, plays and deletes your saved reads. Its menu bar icon
never changes; click it for the controls.
Every read shows the same wave mark, which is
also the app and menu bar icon. It works on
`library.db` and the audio files straight from disk, so the server doesn't need
to be running. **Quitting the app stops any ReadBack server**, including one the
CLI is using, which frees the memory its models hold.

Keys: media keys for play/pause and next/previous. In the window: space, ← →
(5 s), ⌘← ⌘→ (read), ⌘F (library), ⌘, (settings), ⌘Q.

```bash
./build.sh                 # → build/ReadBack.app
open build/ReadBack.app
swift test                 # library and transcript logic
```

Requires macOS 26.

**Voices:** Settings picks the voice for new reads and plays a sample of each.

**New reads:** press ⌘V, drop a link, page photo or folder, or press **+**, pick Summary or
Full and a voice, then **Read it**. The app uses the server on port 8000, or
starts one from this repo's `.venv` (run `scripts/setup.sh` first). The radio
waves button lists new posts from `reader.feeds`; 1–9 picks one.

To test against a throwaway server, use a debug build:
`Readback --try-read <link> -serverPort 8765 -serverConfig <config.yaml> -tryFolder <library>`.

Fonts: IBM Plex Mono and Martian Mono, under the SIL Open Font License
(`Resources/Fonts/`).
