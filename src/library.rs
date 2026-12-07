//! Music library: scan the XDG music directory, read tags with lofty, cache
//! the index (and extracted covers) in ~/.cache/mosaic-music.

use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};

use lofty::prelude::*;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct Track {
    pub title: String,
    pub artist: String,
    pub album: String,
    pub track: u32,
    /// Seconds.
    pub duration: u32,
    /// file:// URL of the audio file ("" in demo mode).
    pub url: String,
    /// file:// URL of the cover image, or "".
    pub cover: String,
    /// Modification time of the file (cache key).
    #[serde(default)]
    pub mtime: u64,
}

const EXTENSIONS: &[&str] = &["mp3", "flac", "ogg", "oga", "opus", "m4a", "aac", "wav"];

fn home() -> PathBuf {
    PathBuf::from(std::env::var("HOME").unwrap_or_default())
}

fn cache_dir() -> PathBuf {
    std::env::var("XDG_CACHE_HOME").map(PathBuf::from).unwrap_or_else(|_| home().join(".cache")).join("mosaic-music")
}

/// XDG_MUSIC_DIR from ~/.config/user-dirs.dirs, else ~/Music.
pub fn music_dir() -> PathBuf {
    let config = std::env::var("XDG_CONFIG_HOME").map(PathBuf::from).unwrap_or_else(|_| home().join(".config"));
    if let Ok(text) = fs::read_to_string(config.join("user-dirs.dirs")) {
        for line in text.lines() {
            if let Some(v) = line.strip_prefix("XDG_MUSIC_DIR=") {
                let v = v.trim_matches('"').replace("$HOME", &home().to_string_lossy());
                return PathBuf::from(v);
            }
        }
    }
    home().join("Music")
}

fn files(dir: &Path, out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else { return };
    for e in entries.flatten() {
        let p = e.path();
        if p.is_dir() {
            files(&p, out);
        } else if p.extension().and_then(|x| x.to_str()).is_some_and(|x| EXTENSIONS.contains(&x.to_lowercase().as_str())) {
            out.push(p);
        }
    }
}

fn mtime(p: &Path) -> u64 {
    fs::metadata(p)
        .and_then(|m| m.modified())
        .ok()
        .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
        .map(|d| d.as_secs())
        .unwrap_or(0)
}

fn url(p: &Path) -> String {
    format!("file://{}", p.display())
}

/// Read one file's tags; the cover is written to the cache once per album.
fn read(path: &Path, covers: &mut HashMap<String, String>) -> Track {
    let stem = path.file_stem().map(|s| s.to_string_lossy().into_owned()).unwrap_or_default();
    let mut t = Track {
        title: stem,
        artist: "Artista desconhecido".into(),
        album: "Álbum desconhecido".into(),
        track: 0,
        duration: 0,
        url: url(path),
        cover: String::new(),
        mtime: mtime(path),
    };
    let Ok(file) = lofty::read_from_path(path) else { return t };
    t.duration = file.properties().duration().as_secs() as u32;
    let Some(tag) = file.primary_tag().or_else(|| file.first_tag()) else { return t };
    if let Some(v) = tag.title() {
        t.title = v.to_string();
    }
    if let Some(v) = tag.artist() {
        t.artist = v.to_string();
    }
    if let Some(v) = tag.album() {
        t.album = v.to_string();
    }
    t.track = tag.track().unwrap_or(0);

    let key = format!("{}\u{1f}{}", t.artist, t.album);
    if let Some(c) = covers.get(&key) {
        t.cover = c.clone();
    } else if let Some(pic) = tag.pictures().first() {
        let dir = cache_dir().join("covers");
        let _ = fs::create_dir_all(&dir);
        let name = format!("{:016x}.img", fxhash(&key));
        let file = dir.join(name);
        if fs::write(&file, pic.data()).is_ok() {
            t.cover = url(&file);
            covers.insert(key, t.cover.clone());
        }
    }
    t
}

fn fxhash(s: &str) -> u64 {
    // FNV-1a, enough for cache file names.
    let mut h: u64 = 0xcbf29ce484222325;
    for b in s.bytes() {
        h ^= b as u64;
        h = h.wrapping_mul(0x100000001b3);
    }
    h
}

/// Scan the library, reusing cached entries whose file didn't change.
pub fn scan() -> Vec<Track> {
    if std::env::var("MOSAIC_MUSIC_DEMO").as_deref() == Ok("1") {
        return demo();
    }
    let index = cache_dir().join("index.json");
    let cached: Vec<Track> = fs::read_to_string(&index).ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default();
    let by_url: HashMap<&str, &Track> = cached.iter().map(|t| (t.url.as_str(), t)).collect();
    let mut covers: HashMap<String, String> =
        cached.iter().filter(|t| !t.cover.is_empty()).map(|t| (format!("{}\u{1f}{}", t.artist, t.album), t.cover.clone())).collect();

    let mut paths = Vec::new();
    files(&music_dir(), &mut paths);
    let mut tracks: Vec<Track> = paths
        .iter()
        .map(|p| match by_url.get(url(p).as_str()) {
            Some(t) if t.mtime == mtime(p) => (*t).clone(),
            _ => read(p, &mut covers),
        })
        .collect();
    tracks.sort_by(|a, b| a.title.to_lowercase().cmp(&b.title.to_lowercase()));

    let _ = fs::create_dir_all(cache_dir());
    if let Ok(json) = serde_json::to_string(&tracks) {
        let _ = fs::write(&index, json);
    }
    tracks
}

fn demo() -> Vec<Track> {
    let mk = |title: &str, artist: &str, album: &str, track: u32, duration: u32| Track {
        title: title.into(),
        artist: artist.into(),
        album: album.into(),
        track,
        duration,
        url: String::new(),
        cover: String::new(),
        mtime: 0,
    };
    vec![
        mk("Amanhecer", "Aurora Boreal", "Luzes do Norte", 1, 214),
        mk("Céu de Inverno", "Aurora Boreal", "Luzes do Norte", 2, 187),
        mk("Estrelas Frias", "Aurora Boreal", "Luzes do Norte", 3, 243),
        mk("Barco a Vela", "Brisa do Mar", "Maré Alta", 1, 198),
        mk("Concha", "Brisa do Mar", "Maré Alta", 2, 175),
        mk("Farol", "Brisa do Mar", "Maré Alta", 3, 231),
        mk("Cidade Acesa", "Circuito", "Noite Elétrica", 1, 205),
        mk("Néon", "Circuito", "Noite Elétrica", 2, 252),
        mk("Pulso", "Circuito", "Noite Elétrica", 3, 189),
        mk("Dança da Chuva", "Delta", "Rio Abaixo", 1, 221),
        mk("Correnteza", "Delta", "Rio Abaixo", 2, 199),
        mk("Ecos", "Eco Sul", "Montanha", 1, 260),
        mk("Pedra Lisa", "Eco Sul", "Montanha", 2, 178),
        mk("Girassol", "Flor de Lis", "Jardim", 1, 193),
        mk("Orvalho", "Flor de Lis", "Jardim", 2, 207),
        mk("Horizonte", "Gaivota", "Litoral", 1, 236),
    ]
}
