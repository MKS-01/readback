<p align="center">
  <img src="docs/media/icon.png" alt="" width="96" height="96">
</p>

<h1 align="center">readback</h1>

<h3 align="center">Your reading list, read aloud on your Mac.</h3>

<p align="center">Links, photos of a page and book scans · Local models, no cloud, no API keys</p>

<p align="center">
  <a href="https://github.com/MKS-01/readback/actions/workflows/ci.yml"><img src="https://github.com/MKS-01/readback/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/Apple_Silicon-MLX-0a0a0a?style=flat-square&logo=apple&logoColor=white" alt="Apple Silicon, MLX">
  <img src="https://img.shields.io/badge/Swift-6.2-0a0a0a?style=flat-square&logo=swift&logoColor=white" alt="Swift 6.2">
  <img src="https://img.shields.io/badge/Python-3.10--3.12-0a0a0a?style=flat-square&logo=python&logoColor=white" alt="Python 3.10 to 3.12">
  <img src="https://img.shields.io/badge/Bun-CLI-0a0a0a?style=flat-square&logo=bun&logoColor=white" alt="Bun CLI">
  <img src="https://img.shields.io/badge/voice-CSM--1B-0a0a0a?style=flat-square" alt="CSM-1B voice">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-0a0a0a?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <a href="#get-started">Get started</a> ·
  <a href="#menu-bar-app">Menu bar app</a> ·
  <a href="docs/SETUP.md">Setup</a> ·
  <a href="docs/ARCHITECTURE.md">Architecture</a>
</p>

<p align="center">
  <img src="docs/media/poster.png" alt="The Mac menu bar app: starting a new read, playing one with its transcript highlighted, and the library" width="900">
</p>

Give readback a link and it extracts the text, summarises it if you ask, and reads it aloud. Every read is saved,
so you can replay it later from the menu bar or the terminal.

readback started as a terminal app. The Swift menu bar app was built later, on the same server and library.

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
```

The first read downloads about 11.5 GB of models, so it is slow once.

## Menu bar app

Needs macOS 26 and Swift 6.2.

```bash
src/mac/build.sh
open src/mac/build/Readback.app
```

- **New read:** press ⌘V, drop a link, page photo or folder, or press **+**. Pick full or summary and a voice.
- **Library:** search, play and delete saved reads. Media keys and Control Center work.
- **Picks:** new posts from the blogs you follow; `1` to `9` reads one.

Playing needs no server; the app starts one for new reads. Quitting the app stops any readback server, including one
the terminal app is using. More: [`src/mac/README.md`](src/mac/README.md).

## Terminal app

```bash
readback-cli              # starts the server for you
```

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

## Picks from your blogs

List the blogs you follow in `config.yaml`, and their newest posts appear as numbered picks in both apps:

```yaml
reader:
  feeds:
    - "https://some-engineering-blog.example/"
    - url: "https://another-blog.example/blog"
      name: "another"
```

A pick is read as a summary. Picks take turns between your sites, and a post you have heard drops off the list.
Sites without RSS work too: readback reads the links on the blog's index page.

## Web dashboard

With the server running, `http://127.0.0.1:8000` lists, plays and deletes saved reads. It can also be
[hosted on a Raspberry Pi](docs/SETUP.md#raspberry-pi).

## Voices and models

- **Voice:** `/voice` switches between a sample cloned voice and two built-in ones. Add your own from a 5 to 8 second
  clip and its exact transcript ([how](docs/SETUP.md#add-a-voice)), or [fine-tune one](src/finetune/README.md).
- **Model:** `/model` lists the MLX chat models you have downloaded and whether each fits in memory. The default,
  `Qwen3.5-9B-4bit`, writes summaries and does the OCR; a text-only model turns off image and scan reads.

All settings: [`docs/SETUP.md`](docs/SETUP.md#configuration).

## How it works

<p align="center">
  <img src="docs/media/how-it-works.svg" alt="A link, photo or book scan goes to the readback server on your Mac, which extracts the text, optionally summarises it, and speaks it. The audio is saved in a library that the menu bar app, the terminal app and the web dashboard play from.">
</p>

The pipeline, server API and design choices are in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## License

[MIT](LICENSE). Built with [Claude Code](https://claude.com/claude-code).
