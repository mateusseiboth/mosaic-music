//! MPRIS (org.mpris.MediaPlayer2) on the session bus, so the shell (lock
//! screen, live tile, Action Center) can show and control playback.

use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use zbus::{Connection, OwnedObjectPath, Variant};

pub const PATH: &str = "/org/mpris/MediaPlayer2";
const PLAYER: &str = "org.mpris.MediaPlayer2.Player";

#[derive(Debug, Clone, Default)]
pub struct State {
    pub playing: bool,
    pub title: String,
    pub artist: String,
    pub album: String,
    pub art: String,
    /// Microseconds.
    pub length: i64,
    pub position: i64,
    pub has_track: bool,
}

/// Commands coming from other programs (shell buttons, headset keys…).
pub enum Command {
    PlayPause,
    Play,
    Pause,
    Stop,
    Next,
    Previous,
}

pub type Shared = Arc<Mutex<State>>;

struct Root;

#[zbus::interface(name = "org.mpris.MediaPlayer2")]
impl Root {
    fn raise(&self) {}
    fn quit(&self) {}
    #[zbus(property)]
    fn can_quit(&self) -> bool {
        false
    }
    #[zbus(property)]
    fn can_raise(&self) -> bool {
        false
    }
    #[zbus(property)]
    fn has_track_list(&self) -> bool {
        false
    }
    #[zbus(property)]
    fn identity(&self) -> String {
        "Música".into()
    }
    #[zbus(property)]
    fn desktop_entry(&self) -> String {
        "org.mosaic.Music".into()
    }
    #[zbus(property)]
    fn supported_uri_schemes(&self) -> Vec<String> {
        vec!["file".into()]
    }
    #[zbus(property)]
    fn supported_mime_types(&self) -> Vec<String> {
        ["audio/mpeg", "audio/flac", "audio/ogg", "audio/mp4"].map(String::from).to_vec()
    }
}

struct Player {
    state: Shared,
    commands: Box<dyn Fn(Command) + Send + Sync>,
}

fn metadata(s: &State) -> HashMap<String, Variant<'static>> {
    let mut m: HashMap<String, Variant<'static>> = HashMap::new();
    if let Ok(p) = OwnedObjectPath::try_from("/org/mosaic/Music/track/current") {
        m.insert("mpris:trackid".into(), Variant::from(p));
    }
    m.insert("mpris:length".into(), Variant::from(s.length));
    m.insert("xesam:title".into(), Variant::from(s.title.clone()));
    m.insert("xesam:artist".into(), Variant::from(vec![s.artist.clone()]));
    m.insert("xesam:album".into(), Variant::from(s.album.clone()));
    if !s.art.is_empty() {
        m.insert("mpris:artUrl".into(), Variant::from(s.art.clone()));
    }
    m
}

fn status(s: &State) -> &'static str {
    if !s.has_track {
        "Stopped"
    } else if s.playing {
        "Playing"
    } else {
        "Paused"
    }
}

#[zbus::interface(name = "org.mpris.MediaPlayer2.Player")]
impl Player {
    fn next(&self) {
        (self.commands)(Command::Next)
    }
    fn previous(&self) {
        (self.commands)(Command::Previous)
    }
    fn pause(&self) {
        (self.commands)(Command::Pause)
    }
    fn play_pause(&self) {
        (self.commands)(Command::PlayPause)
    }
    fn stop(&self) {
        (self.commands)(Command::Stop)
    }
    fn play(&self) {
        (self.commands)(Command::Play)
    }

    #[zbus(property)]
    fn playback_status(&self) -> String {
        status(&self.state.lock().unwrap()).into()
    }
    #[zbus(property)]
    fn metadata(&self) -> HashMap<String, Variant<'static>> {
        metadata(&self.state.lock().unwrap())
    }
    #[zbus(property)]
    fn position(&self) -> i64 {
        self.state.lock().unwrap().position
    }
    #[zbus(property)]
    fn rate(&self) -> f64 {
        1.0
    }
    #[zbus(property)]
    fn volume(&self) -> f64 {
        1.0
    }
    #[zbus(property)]
    fn can_go_next(&self) -> bool {
        true
    }
    #[zbus(property)]
    fn can_go_previous(&self) -> bool {
        true
    }
    #[zbus(property)]
    fn can_play(&self) -> bool {
        true
    }
    #[zbus(property)]
    fn can_pause(&self) -> bool {
        true
    }
    #[zbus(property)]
    fn can_seek(&self) -> bool {
        false
    }
    #[zbus(property)]
    fn can_control(&self) -> bool {
        true
    }
}

/// Own the MPRIS name and serve. Returns the connection, used afterwards
/// to announce changes (PropertiesChanged).
pub fn start(state: Shared, commands: Box<dyn Fn(Command) + Send + Sync>) -> zbus::Result<Connection> {
    zbus::block_on(
        zbus::connection::Builder::session()
            .name("org.mpris.MediaPlayer2.mosaic_music")
            .serve_at(PATH, Root)
            .serve_at(PATH, Player { state, commands })
            .build(),
    )
}

/// Tell listeners the playback status and metadata changed.
pub fn announce(conn: &Connection, s: &State) {
    let mut changed: HashMap<&str, Variant> = HashMap::new();
    changed.insert("PlaybackStatus", Variant::from(status(s)));
    changed.insert("Metadata", Variant::from(metadata(s)));
    let invalidated: Vec<&str> = vec![];
    let _ = zbus::block_on(conn.emit_signal(
        None::<&str>,
        PATH,
        "org.freedesktop.DBus.Properties",
        "PropertiesChanged",
        &(PLAYER, changed, invalidated),
    ));
}
