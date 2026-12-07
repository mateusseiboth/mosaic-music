# mosaic-music

The Music app of **Mosaic**, a Linux phone shell with the look of Windows Phone 8.1 / 10 Mobile: your collection in a pivot, album grid, letter jump grid, and the now playing screen with the artist's name running off the edge.

| Artists | Albums | Songs |
|---|---|---|
| ![Artists](docs/screenshots/artists.png) | ![Albums](docs/screenshots/albums.png) | ![Songs](docs/screenshots/songs.png) |

| Album | Now playing | Jump grid |
|---|---|---|
| ![Album](docs/screenshots/album-playing.png) | ![Now playing](docs/screenshots/now-playing.png) | ![Jump](docs/screenshots/jump.png) |

(Screenshots use demo data, `MOSAIC_MUSIC_DEMO=1`.)

## What it does

- Collection pivot: **artistas | álbuns | músicas | listas de reprodução**, lower-case headers, letter tiles and the jump grid, album grid with covers (or a coloured square with the album's initial when there is none).
- Artist and album pages with track list; the playing song in the accent colour.
- Now playing: cover, song, album, progress with elapsed and remaining time, round previous / play-pause / next buttons, shuffle and repeat (none / all / one) in the app bar; swipe the cover to change song. "Previous" a few seconds into a song restarts it.
- "Tocando agora" strip at the bottom of the collection.
- Playback with Qt Multimedia (FFmpeg backend). Scans the XDG music folder (`~/Music` by default) for mp3, flac, ogg, opus, m4a, aac and wav; tags and embedded covers read with [lofty](https://crates.io/crates/lofty); the index and covers are cached in `~/.cache/mosaic-music` and only changed files are read again ("atualizar coleção" in the app bar menu rescans).
- **MPRIS** (`org.mpris.MediaPlayer2.mosaic_music`): other programs — the shell's lock screen and live tile later, headset buttons, `playerctl` — see what's playing and can play, pause, skip.

Part of Mosaic — see [mosaic-shell](https://github.com/mateusseiboth/mosaic-shell), [mosaic-controls](https://github.com/mateusseiboth/mosaic-controls), [mosaic-settings](https://github.com/mateusseiboth/mosaic-settings) and [mosaic-messaging](https://github.com/mateusseiboth/mosaic-messaging).

## Building

Needs Rust, Qt 6 (Base, Declarative, Multimedia) and [mosaic-controls](https://github.com/mateusseiboth/mosaic-controls) checked out next to this repository:

```sh
git clone https://github.com/mateusseiboth/mosaic-controls
git clone https://github.com/mateusseiboth/mosaic-music
cd mosaic-music
cargo run                       # your ~/Music
MOSAIC_MUSIC_DEMO=1 cargo run   # made-up library, no files needed
```

Install `target/release/mosaic-music` in `PATH` and `dist/org.mosaic.Music.desktop` in `/usr/share/applications`. Arch: `qt6-multimedia qt6-multimedia-ffmpeg`.

## Not affiliated with Microsoft

Independent project inspired by the Windows Phone design; not affiliated with or endorsed by Microsoft. Windows Phone is a trademark of Microsoft Corporation. No Microsoft code, fonts, icons or sounds are included.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
