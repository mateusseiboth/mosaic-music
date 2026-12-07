//! QML elements: `Library` (tracks as JSON, rescanned on a thread) and
//! `Mpris` (publishes what's playing, relays remote commands).

#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;

        include!("app_id.h");
        fn set_desktop_file_name(name: &QString);
    }

    #[auto_cxx_name]
    extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qproperty(QString, tracks_json)]
        #[qproperty(bool, scanning)]
        #[qproperty(bool, demo)]
        type Library = super::LibraryRust;

        #[qinvokable]
        fn rescan(self: Pin<&mut Library>);

        #[qobject]
        #[qml_element]
        type Mpris = super::MprisRust;

        /// Publish the current state (position and length in seconds).
        #[qinvokable]
        fn update(self: &Mpris, playing: bool, title: &QString, artist: &QString, album: &QString, art: &QString, position: f64, length: f64);

        #[qsignal]
        fn play_pause_requested(self: Pin<&mut Mpris>);
        #[qsignal]
        fn play_requested(self: Pin<&mut Mpris>);
        #[qsignal]
        fn pause_requested(self: Pin<&mut Mpris>);
        #[qsignal]
        fn next_requested(self: Pin<&mut Mpris>);
        #[qsignal]
        fn previous_requested(self: Pin<&mut Mpris>);
    }

    impl cxx_qt::Threading for Library {}
    impl cxx_qt::Initialize for Library {}
    impl cxx_qt::Threading for Mpris {}
    impl cxx_qt::Initialize for Mpris {}
}

use core::pin::Pin;
use std::sync::mpsc::{self, Sender};
use std::sync::{Arc, Mutex};

use cxx_qt::{CxxQtType, Threading};
use cxx_qt_lib::QString;

use crate::library;
use crate::mpris::{self, Command, State};

// ---------------------------------------------------------------------------

#[derive(Default)]
pub struct LibraryRust {
    tracks_json: QString,
    scanning: bool,
    demo: bool,
}

impl cxx_qt::Initialize for qobject::Library {
    fn initialize(mut self: Pin<&mut Self>) {
        self.as_mut().set_tracks_json(QString::from("[]"));
        self.as_mut().set_demo(std::env::var("MOSAIC_MUSIC_DEMO").as_deref() == Ok("1"));
        self.rescan();
    }
}

impl qobject::Library {
    fn rescan(mut self: Pin<&mut Self>) {
        if *self.scanning() {
            return;
        }
        self.as_mut().set_scanning(true);
        let qt = self.qt_thread();
        std::thread::spawn(move || {
            let tracks = library::scan();
            let json = serde_json::to_string(&tracks).unwrap_or_else(|_| "[]".into());
            let _ = qt.queue(move |mut o| {
                o.as_mut().set_tracks_json(QString::from(&json));
                o.as_mut().set_scanning(false);
            });
        });
    }
}

// ---------------------------------------------------------------------------

#[derive(Default)]
pub struct MprisRust {
    state: Arc<Mutex<State>>,
    changes: Option<Sender<()>>,
}

impl cxx_qt::Initialize for qobject::Mpris {
    fn initialize(mut self: Pin<&mut Self>) {
        let state = self.state.clone();
        let qt = self.qt_thread();
        let (tx, rx) = mpsc::channel::<()>();
        self.as_mut().rust_mut().changes = Some(tx);

        std::thread::spawn(move || {
            let commands = Box::new(move |c: Command| {
                let _ = qt.queue(move |mut o| match c {
                    Command::PlayPause => o.as_mut().play_pause_requested(),
                    Command::Play => o.as_mut().play_requested(),
                    Command::Pause | Command::Stop => o.as_mut().pause_requested(),
                    Command::Next => o.as_mut().next_requested(),
                    Command::Previous => o.as_mut().previous_requested(),
                });
            });
            let conn = match mpris::start(state.clone(), commands) {
                Ok(c) => c,
                Err(e) => {
                    eprintln!("mosaic-music: MPRIS not available: {e}");
                    return;
                }
            };
            // After block_on returned, zbus's helper thread serves the bus;
            // this thread only announces changes.
            while rx.recv().is_ok() {
                let s = state.lock().unwrap().clone();
                mpris::announce(&conn, &s);
            }
        });
    }
}

impl qobject::Mpris {
    #[allow(clippy::too_many_arguments)]
    fn update(&self, playing: bool, title: &QString, artist: &QString, album: &QString, art: &QString, position: f64, length: f64) {
        let changed = {
            let mut s = self.state.lock().unwrap();
            let new = State {
                playing,
                title: title.to_string(),
                artist: artist.to_string(),
                album: album.to_string(),
                art: art.to_string(),
                length: (length * 1e6) as i64,
                position: (position * 1e6) as i64,
                has_track: !title.is_empty(),
            };
            let changed = s.playing != new.playing || s.title != new.title || s.artist != new.artist || s.has_track != new.has_track;
            *s = new;
            changed
        };
        if changed && let Some(tx) = &self.changes {
            let _ = tx.send(());
        }
    }
}
