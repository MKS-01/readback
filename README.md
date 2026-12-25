<p align="center">
  <img src="docs/media/wordmark.png" alt="readback" width="260">
</p>

<h3 align="center">Your reading list, read aloud on your Mac.</h3>

<p align="center">Links, photos of a page and book scans · Local models, no cloud, no API keys</p>

<p align="center">
  <a href="https://github.com/MKS-01/readback/actions/workflows/ci.yml"><img src="https://github.com/MKS-01/readback/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/Apple_Silicon-MLX-0a0a0a?style=flat-square&logo=apple&logoColor=white" alt="Apple Silicon, MLX">
  <img src="https://img.shields.io/badge/voice-CSM--1B-0a0a0a?style=flat-square" alt="CSM-1B voice">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-0a0a0a?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <img src="docs/media/cli-player.png" alt="The readback terminal player: title, progress bar, and a transcript highlighted in blue up to the word being spoken" width="640">
</p>

Paste a link, or pick a new post from the blogs you follow. readback extracts the text, summarises it if you ask,
and reads it to you in the terminal. Every read is saved, so you can replay it later.

- **Reads** articles, photos of a page, and whole folders of book scans.
- **Full or summary:** the text as written, or a short spoken explanation of up to 250 words.
- **Follows along:** in a summary, each word is highlighted as it is spoken.
- **Runs on your Mac:** the summary, OCR and voice models are all local. The network is used only to fetch pages
  and feeds, and to download the models once.

A 1,440-word article is summarised and voiced in 38 seconds on an M5 Pro with 48 GB.

## Get started

Needs a Mac with Apple Silicon, Python 3.10 to 3.12, and [Bun](https://bun.sh).

```bash
git clone https://github.com/MKS-01/readback.git && cd readback
bash scripts/setup.sh     # installs everything; safe to run again
readback-cli              # starts the server for you
```

Paste a link and press enter. The first read downloads about 11.5 GB of models, so it is slow once.

| Type or press | What it does |
|---|---|
| a link, an image path, a folder or a glob | Read it |
| `1` to `9` | Read that numbered pick |
| `/mode` | Switch between full and summary |
| `/lib` | Browse and replay past reads |
| `space` · `←` `→` · `+` `-` · `t` | Pause · seek 5 s · speed · transcript |
| `/help` | List every command |

All commands and keys: [`src/cli/README.md`](src/cli/README.md). Manual install and troubleshooting:
[`docs/SETUP.md`](docs/SETUP.md).

## Latest picks

List the blogs you follow in `config.yaml`, and their newest posts are waiting when the terminal app opens:

```yaml
reader:
  feeds:
    - "https://some-engineering-blog.example/"
    - url: "https://another-blog.example/blog"
      name: "another"
```

Press a number to hear that post as a summary. Picks take turns between your sites, and a post you have heard drops
off the list. Sites without RSS work too: readback reads the links on the blog's index page. `/feed` checks for new
posts now.

## Mac menu bar app

Plays your saved reads from the menu bar and makes new ones: press ⌘V, drop a
link, or press +. Playing needs no server; the app starts one for new reads.
Needs macOS 26: `src/mac/build.sh`, then `open src/mac/build/Readback.app`.

## Dashboard

With the server running, open `http://127.0.0.1:8000` to search, sort, replay and delete past reads.

It only plays saved audio, so it needs no GPU. You can also
[host it on a Raspberry Pi](docs/SETUP.md#raspberry-pi) and listen from any browser on your network.

## Voices and models

- **Voice:** `/voice` switches between a sample cloned voice and two built-in ones. Add your own from a 5 to 8 second
  clip and its exact transcript ([how](docs/SETUP.md#add-a-voice)), or [fine-tune one](src/finetune/README.md).
- **Model:** `/model` lists the MLX chat models you have downloaded and whether each fits in memory. The default,
  `Qwen3.5-9B-4bit`, writes summaries and does the OCR; a text-only model turns off image and scan reads.

All settings: [`docs/SETUP.md`](docs/SETUP.md#configuration).

## How it works

<p align="center">
  <img src="docs/media/how-it-works.svg" alt="A link, photo or book scan goes to the readback server on your Mac, which extracts the text, optionally summarises it, and speaks it. The audio is saved in a library that the terminal app and the web dashboard play from.">
</p>

The pipeline, server API and design choices are in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## License

[MIT](LICENSE). Built with [Claude Code](https://claude.com/claude-code).
