// Quorzant Linux - Isla dinamica (Quickshell). Base: IslaView.qml (diseno) + este envoltorio con datos reales:
// MPRIS (musica), wpctl/brightnessctl (volumen y brillo), NetworkManager/BlueZ (Wi-Fi y Bluetooth via quorzant-net),
// quorzant-stat (CPU, RAM, microfono, camara, escudo), servidor de notificaciones propio (avisos) y temporizador.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

Scope {
    id: root
    readonly property string net: "/usr/libexec/quorzant-net"
    property int timerTotal: 0
    property int timerEnd: 0

    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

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

            // ----- Controles -----
            onSetVol: v => { view.vol = v; root.sh("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ " + v + "%") }
            onSetBri: v => { view.bri = v; root.sh("brightnessctl set " + v + "%") }
            onToggleWifi: { root.sh(root.net + " wifi-toggle"); refreshLater.restart() }
            onToggleBt: { root.sh(root.net + " bt-toggle"); refreshLater.restart() }
            onToggleDnd: view.dnd = !view.dnd

            // ----- Temporizador -----
            onStartTimer: m => {
                root.timerTotal = m * 60
                root.timerEnd = Math.floor(Date.now() / 1000) + m * 60
                view.timerLeft = m * 60
                view.activity = 1
                view.activityText = view.clock(m * 60)
            }
            onStopTimer: { view.timerLeft = -1; view.activity = -1 }
            onClearNotes: view.notes = []

            // Burbuja de actividad = temporizador en marcha
            Timer {
                interval: 500; repeat: true; running: view.timerLeft >= 0
                onTriggered: {
                    const left = root.timerEnd - Math.floor(Date.now() / 1000)
                    if (left <= 0) {
                        view.timerLeft = -1; view.activity = -1
                        view.notify("Temporizador", "Terminó el tiempo")
                    } else {
                        view.timerLeft = left
                        view.activity = left / root.timerTotal
                        view.activityText = view.clock(left)
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "island"
        function toggle(): void { view.mode = view.mode === "big" ? "min" : "big" }
        function notes(): void { view.page = 4; view.mode = "big" }
        function page(n: int): void { view.page = n; view.mode = "big" }
    }

    // ---------- avisos: la isla es el servidor de notificaciones ----------
    NotificationServer {
        keepOnReload: true
        bodySupported: true
        onNotification: n => {
            n.tracked = true
            view.notes = [{ title: n.summary, text: n.body }].concat(view.notes).slice(0, 20)
            if (!view.dnd) view.notify(n.summary, n.body)
        }
    }

    // ---------- datos del sistema ----------
    Process {
        id: vol
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf \"%d\", $2*100+0.5}'"]
        stdout: StdioCollector { onStreamFinished: view.vol = parseInt(text) || 0 }
    }
    Process {
        id: bri
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{gsub(\"%\",\"\",$4); print $4}'"]
        stdout: StdioCollector { onStreamFinished: view.bri = parseInt(text) || 0 }
    }
    Process {
        id: wifi
        command: [root.net, "wifi-state"]
        stdout: StdioCollector { onStreamFinished: view.wifiOn = text.trim() === "enabled" }
    }
    Process {
        id: bt
        command: [root.net, "bt-state"]
        stdout: StdioCollector { onStreamFinished: view.btOn = text.trim() === "enabled" }
    }
    Process {
        id: stat
        command: ["/usr/libexec/quorzant-stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ").map(x => parseInt(x))
                if (p.length >= 5) { view.cpu = p[0]; view.mem = p[1]; view.mic = p[2] === 1; view.cam = p[3] === 1; view.shield = p[4] === 1 }
            }
        }
    }
    function refresh() {
        if (view.page === 1) { vol.running = true; bri.running = true; wifi.running = true; bt.running = true }
        if (view.page === 3) stat.running = true
    }
    Connections {
        target: view
        function onPageChanged() { root.refresh() }
        function onModeChanged() { if (view.mode === "big") root.refresh() }
    }
    Timer { id: refreshLater; interval: 1500; onTriggered: root.refresh() }
    Timer { interval: 2500; repeat: true; running: view.mode === "big" && view.page === 3; onTriggered: stat.running = true }
}
