# Darkweb

**Darkweb Studio** is a local video production studio for YouTube channels: one executable that is both a CLI
(`darkweb`) and a web panel running only on your machine. Scripts, narration, scenes, renders, thumbnails, Shorts,
live-stream clips and publishing, all from one place. Your channels, videos and settings stay in a folder on your
computer (`~/Darkweb` by default).

This repository only publishes the **releases** (executables for macOS, Linux and Windows), the installers and the
license.

## Install

macOS / Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/thecodecodex/darkweb/main/install.sh | bash
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/thecodecodex/darkweb/main/install.ps1 | iex
```

The installer downloads the latest release to `~/.darkweb/bin`, checks its SHA-256, runs `darkweb setup` (creates
`~/Darkweb` and unpacks the program files: engine, templates, guides), adds **Darkweb Studio** to your system's app
list and installs the external tools in pinned versions (`darkweb setup ffmpeg node python ytdlp edge-tts`). No GitHub
account is needed.

- `DARKWEB_HOME` picks another data folder; `DARKWEB_INSTALL_DIR` another folder for the executable.
- `DARKWEB_NO_SETUP=1` skips the tools, `DARKWEB_NO_APP=1` the app shortcut and `DARKWEB_NO_OPEN=1` opening the Studio.
- The realistic voice (PyTorch, several GB) is optional: `darkweb setup voice`.
- `darkweb setup status` shows what is installed and where.
- While no stable release is published, the installer takes the newest `dev` release and says so; switch with
  `darkweb update --channel estavel` once a stable one is out.
- Prefer manual install? Download the file for your system from
  [Releases](https://github.com/thecodecodex/darkweb/releases/latest) and compare it with `checksums.txt`.

## Updates

`darkweb update` (and the Studio, in the background) installs new versions from this repository. Every release's
`checksums.txt` is signed (Ed25519, `checksums.txt.sig`) and the updater refuses a release whose signature does not
match the key built into the executable. `darkweb update --rollback` goes back to the previous version. After an
update, the new program files are unpacked into your data folder without touching your channels, settings, videos or
any file you changed (the new version of those goes to `<file>.new`).

Channels: `estavel` (stable, default) and `dev` (every change, marked as pre-release):
`darkweb update --channel dev`.

Large files (template previews and speech-recognition models) are downloaded on first use from the `assets` release
of this repository, each one checked against a pinned SHA-256.

## License

Darkweb is free to use, copy and redistribute, **but it may not be sold**. It is licensed under the
[PolyForm Noncommercial License 1.0.0](LICENSE) with an additional permission:

- ✅ Use it for anything, at home or at work, including inside companies.
- ✅ Share copies with anyone, free of charge, keeping the `LICENSE` file.
- ❌ Selling it, charging for downloads, installation, hosting or access, or bundling it in a paid product or
  service.

Any other commercial use needs a separate written license. See [LICENSE](LICENSE) for the binding terms.

> **Em português:** o Darkweb é livre para usar (inclusive no trabalho e em empresas), copiar e redistribuir
> gratuitamente, mas é proibido vendê-lo, cobrar por ele ou incluí-lo em produto ou serviço pago. Os termos
> que valem são os do arquivo [LICENSE](LICENSE).
