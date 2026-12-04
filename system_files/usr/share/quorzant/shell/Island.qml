// Quorzant Linux - Isla dinamica (Quickshell). Base: IslaView.qml (diseno) + envoltorio con MPRIS.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Mpris

Scope {
    PanelWindow {
        anchors.top: true
        margins.top: 8
        implicitWidth: 760
        implicitHeight: 280
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qz-island"
        // solo la isla y la burbuja reciben clics; el resto pasa a las ventanas
        mask: Region {
            item: view.island
            Region { item: view.bubble }
        }

        IslaView {
            id: view
            iconDir: "file:///usr/share/quorzant/island/iconos/"
            readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
            playing: player ? player.isPlaying : false
            title: player ? player.trackTitle : ""
            artist: player ? player.trackArtist : ""
            art: player ? player.trackArtUrl : ""
            length: player && player.lengthSupported ? player.length : 0
            onPlayPause: if (player && player.canTogglePlaying) player.togglePlaying()
            onNext: if (player && player.canGoNext) player.next()
            onPrevious: if (player && player.canGoPrevious) player.previous()
            Timer {
                interval: 1000; repeat: true; running: view.playing
                onTriggered: view.position = view.player ? view.player.position : 0
            }
        }
    }
}
