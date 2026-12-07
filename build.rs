use cxx_qt_build::{CxxQtBuilder, QmlFile, QmlModule};

fn main() {
    let files = [
        "qml/Main.qml",
        "qml/Player.qml",
        "qml/CollectionPage.qml",
        "qml/LetterList.qml",
        "qml/AlbumGrid.qml",
        "qml/Cover.qml",
        "qml/DetailPage.qml",
        "qml/NowPlayingPage.qml",
        "qml/NowPlayingBar.qml",
        "qml/RoundButton.qml",
    ]
    .map(QmlFile::from);
    CxxQtBuilder::new_qml_module(QmlModule::new("Mosaic.Music").qml_files(files))
        .qt_module("Quick")
        .include_dir("include")
        .file("src/bridge.rs")
        .build();
}
