// Quorzant Linux - Isla dinamica "Quorzant Violet" (Quickshell), en el centro de la barra superior.
// Reposo: disco + hora + ecualizador. Hover: crece. Clic: se abre con 5 pestanas (musica, ajustes, historial,
// rendimiento, notificaciones). Aviso: se expande unos segundos. Datos reales: MPRIS, wpctl, brightnessctl, /proc.
// IPC:  quickshell -p .../shell.qml ipc call island toggle | notes
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

Scope {
    id: root

    property bool opened: false
    property int tab: 0
    property string toastTitle: ""
    property string toastBody: ""
    property bool toast: false
    property var history: []
    property var recents: []
    property var perf: ({ cpu: 0, mem: 0, mic: 0, cam: 0, shield: 0 })
    property int vol: 0
    property int bri: 0
    property var now: new Date()

    readonly property var player: {
        const l = Mpris.players.values
        for (let i = 0; i < l.length; i++) if (l[i].isPlaying) return l[i]
        return l.length > 0 ? l[0] : null
    }
    readonly property bool playing: player !== null && player.isPlaying

    IpcHandler {
        target: "island"
        function toggle(): void { root.opened = !root.opened }
        function notes(): void { root.tab = 4; root.opened = true }
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // ---------- avisos (reemplaza al servidor de notificaciones) ----------
    NotificationServer {
        keepOnReload: true
        bodySupported: true
        onNotification: n => {
            n.tracked = true
            root.toastTitle = n.summary
            root.toastBody = n.body
            root.history = [{ title: n.summary, body: n.body, app: n.appName }].concat(root.history).slice(0, 20)
            root.toast = true
            toastTimer.restart()
        }
    }
    Timer { id: toastTimer; interval: 5000; onTriggered: root.toast = false }

    // ---------- datos del sistema ----------
    Process {
        id: perfProc
        command: ["/usr/libexec/quorzant-stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ").map(x => parseInt(x))
                if (p.length >= 5) root.perf = { cpu: p[0], mem: p[1], mic: p[2], cam: p[3], shield: p[4] }
            }
        }
    }
    Process {
        id: recentProc
        command: ["/usr/libexec/quorzant-recent"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.recents = text.trim().split("\n").filter(x => x !== "").map(p => {
                    const a = p.split("/"); return { path: p, name: a[a.length - 1], dir: a.length > 1 ? a[a.length - 2] : "" }
                })
            }
        }
    }
    Process {
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf \"%d\", $2*100+0.5}'"]
        stdout: StdioCollector { onStreamFinished: root.vol = parseInt(text) || 0 }
    }
    Process {
        id: briProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{gsub(\"%\",\"\",$4); print $4}'"]
        stdout: StdioCollector { onStreamFinished: root.bri = parseInt(text) || 0 }
    }
    function refresh() {
        if (tab === 1) { volProc.running = true; briProc.running = true }
        if (tab === 2) recentProc.running = true
        if (tab === 3) perfProc.running = true
    }
    onTabChanged: refresh()
    onOpenedChanged: if (opened) refresh()
    Timer { interval: 8000; running: !root.opened; repeat: true; triggeredOnStart: true; onTriggered: perfProc.running = true }
    Timer { interval: 2500; running: root.opened && (root.tab === 3); repeat: true; onTriggered: perfProc.running = true }
    Timer { interval: 1000; running: root.opened && root.tab === 0 && root.player !== null; repeat: true; onTriggered: root.player.positionChanged() }

    function setVol(v) { root.vol = v; Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", v + "%"]) }
    function setBri(v) { root.bri = v; Quickshell.execDetached(["brightnessctl", "set", v + "%"]) }
    function mmss(s) { const m = Math.floor(s / 60), r = Math.floor(s % 60); return m + ":" + (r < 10 ? "0" : "") + r }

    PanelWindow {
        id: win
        anchors { top: true }
        margins.top: 9
        implicitWidth: 760
        implicitHeight: 290
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "qz-island"
        mask: Region { item: pill; Region { item: bubble } }


        // Burbuja de actividad: aparece cuando algo usa el microfono o la camara (datos reales de quorzant-stat)
        Rectangle {
            id: bubble
            readonly property string what: root.perf.cam === 1 ? "Cámara" : root.perf.mic === 1 ? "Micrófono" : ""
            visible: what !== "" && !root.opened
            x: pill.x + pill.width + 8
            y: 0
            width: bl.implicitWidth + 50; height: 34; radius: 17
            color: "#000000"
            Rectangle {
                x: 9; anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20; radius: 10; color: "transparent"
                border.width: 3; border.color: "#9d6bff"
            }
            Text {
                id: bl
                x: 38; anchors.verticalCenter: parent.verticalCenter
                text: bubble.what; color: "#ffffff"
                font.family: "Plus Jakarta Sans"; font.pixelSize: 12
            }
        }

        Rectangle {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            color: "#000000"
            clip: true
            readonly property bool big: root.opened
            readonly property bool small: root.toast && !root.opened
            width: big ? 470 : small ? 400 : (hov.hovered ? 320 : 300)
            height: big ? 262 : small ? 58 : (hov.hovered ? 36 : 34)
            radius: big ? 28 : height / 2
            Behavior on width  { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.34, 1.35, 0.5, 1, 1, 1] } }
            Behavior on height { NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.34, 1.35, 0.5, 1, 1, 1] } }
            Behavior on radius { NumberAnimation { duration: 400 } }

            HoverHandler { id: hov; onHoveredChanged: { if (!hovered && root.opened) closeTimer.restart(); else closeTimer.stop() } }
            Timer { id: closeTimer; interval: 900; onTriggered: root.opened = false }
            MouseArea { anchors.fill: parent; z: -1; onClicked: root.opened = !root.opened }

            // ---------------- reposo ----------------
            Item {
                anchors.fill: parent
                visible: !root.opened && !root.toast
                opacity: visible ? 1 : 0

                Rectangle {
                    x: 8; anchors.verticalCenter: parent.verticalCenter
                    width: 24; height: 24; radius: 12
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "#9d6bff" }
                        GradientStop { position: 1; color: "#ff7ab8" }
                    }
                    clip: true
                    Image {
                        anchors.fill: parent
                        visible: root.player !== null && root.player.trackArtUrl !== ""
                        source: root.player ? root.player.trackArtUrl : ""
                        fillMode: Image.PreserveAspectCrop
                    }
                    Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: "#000000"; border.width: 1; border.color: "#66ffffff" }
                    Rectangle { anchors.centerIn: parent; width: 3; height: 3; radius: 1.5; color: "#ffffff" }
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 7
                    Text {
                        anchors.baseline: dt.baseline
                        text: Qt.formatDateTime(root.now, "HH:mm")
                        color: "#ffffff"
                        font.family: "Plus Jakarta Sans"; font.pixelSize: 14; font.weight: Font.ExtraBold
                    }
                    Text {
                        id: dt
                        text: Qt.formatDateTime(root.now, "ddd d").toLowerCase()
                        color: "#a99bc4"
                        font.family: "Plus Jakarta Sans"; font.pixelSize: 11
                    }
                }
                Eq { x: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; running: root.playing; opacity: root.playing ? 1 : 0.55 }
            }

            // ---------------- aviso ----------------
            Item {
                anchors.fill: parent
                visible: root.toast && !root.opened
                Rectangle {
                    x: 14; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17; color: "#9d6bff"
                    Text { anchors.centerIn: parent; text: ""; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 16 }
                }
                Column {
                    x: 60; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 76
                    Text { width: parent.width; text: root.toastTitle; elide: Text.ElideRight; color: "#ffffff"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.DemiBold }
                    Text { width: parent.width; text: root.toastBody; elide: Text.ElideRight; color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 11 }
                }
            }

            // ---------------- abierta ----------------
            Item {
                id: full
                anchors.fill: parent
                visible: root.opened

                // 0 Musica
                Item {
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: bar.top }
                    visible: root.tab === 0
                    Text {
                        visible: root.player === null
                        anchors.centerIn: parent
                        text: "Nada reproduciéndose"
                        color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13
                    }
                    Item {
                        anchors.fill: parent
                        anchors.margins: 22
                        visible: root.player !== null
                        Rectangle {
                            id: art
                            width: 66; height: 66; radius: 16
                            gradient: Gradient { GradientStop { position: 0; color: "#9d6bff" } GradientStop { position: 1; color: "#ff7ab8" } }
                            clip: true
                            Image {
                                anchors.fill: parent
                                visible: root.player !== null && root.player.trackArtUrl !== ""
                                source: root.player ? root.player.trackArtUrl : ""
                                fillMode: Image.PreserveAspectCrop
                            }
                        }
                        Column {
                            x: 80; y: 8
                            width: parent.width - 140
                            Text { width: parent.width; text: root.player ? root.player.trackTitle : ""; elide: Text.ElideRight; color: "#ffffff"; font.family: "Plus Jakarta Sans"; font.pixelSize: 15; font.weight: Font.DemiBold }
                            Text { width: parent.width; text: root.player ? root.player.trackArtist : ""; elide: Text.ElideRight; color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12 }
                        }
                        Eq { anchors.right: parent.right; y: 12; running: root.playing }
                        Row {
                            y: 82; width: parent.width; spacing: 10
                            Text { width: 34; text: root.player ? root.mmss(root.player.position) : "0:00"; color: "#a99bc4"; font.family: "JetBrains Mono"; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle {
                                width: parent.width - 88; height: 6; radius: 3; color: "#26ffffff"; anchors.verticalCenter: parent.verticalCenter
                                Rectangle {
                                    width: root.player && root.player.length > 0 ? parent.width * Math.min(1, root.player.position / root.player.length) : 0
                                    height: parent.height; radius: 3; color: "#9d6bff"
                                }
                            }
                            Text { width: 34; text: root.player ? root.mmss(root.player.length) : "0:00"; color: "#a99bc4"; font.family: "JetBrains Mono"; font.pixelSize: 10; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                        }
                        Row {
                            y: 108
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 26
                            Text { text: ""; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter
                                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: if (root.player) root.player.previous() } }
                            Rectangle {
                                width: 42; height: 42; radius: 21; color: "#ffffff"
                                Text { anchors.centerIn: parent; text: root.playing ? "" : ""; color: "#000000"; font.family: "lucide"; font.pixelSize: 18 }
                                MouseArea { anchors.fill: parent; onClicked: if (root.player) root.player.togglePlaying() }
                            }
                            Text { text: ""; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 20; anchors.verticalCenter: parent.verticalCenter
                                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: if (root.player) root.player.next() } }
                        }
                    }
                }

                // 1 Ajustes rapidos
                Column {
                    visible: root.tab === 1
                    x: 26; y: 30; width: parent.width - 52; spacing: 26
                    Repeater {
                        model: [ { g: "", k: "vol" }, { g: "", k: "bri" } ]
                        delegate: Item {
                            required property var modelData
                            width: parent.width; height: 30
                            readonly property int val: modelData.k === "vol" ? root.vol : root.bri
                            Text { text: modelData.g; color: "#e8e9ec"; font.family: "lucide"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle {
                                x: 36; width: parent.width - 100; height: 8; radius: 4; color: "#26ffffff"; anchors.verticalCenter: parent.verticalCenter
                                Rectangle { width: parent.width * val / 100; height: parent.height; radius: 4; color: "#9d6bff" }
                                MouseArea {
                                    anchors.fill: parent; anchors.topMargin: -10; anchors.bottomMargin: -10
                                    function put(mx) { const v = Math.max(0, Math.min(100, Math.round(100 * mx / width))); if (modelData.k === "vol") root.setVol(v); else root.setBri(Math.max(1, v)) }
                                    onPressed: mouse => put(mouse.x)
                                    onPositionChanged: mouse => put(mouse.x)
                                }
                            }
                            Text { anchors.right: parent.right; text: val + "%"; color: "#ffffff"; font.family: "JetBrains Mono"; font.pixelSize: 12; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                }

                // 2 Historial (archivos recientes reales)
                Column {
                    visible: root.tab === 2
                    x: 22; y: 20; width: parent.width - 44; spacing: 6
                    Text { visible: root.recents.length === 0; text: "Sin archivos recientes"; color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13; topPadding: 60; anchors.horizontalCenter: parent.horizontalCenter }
                    Repeater {
                        model: root.recents
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width; height: 40; radius: 12; color: rm.containsMouse ? "#1fffffff" : "#0fffffff"
                            Text { x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28; elide: Text.ElideRight
                                text: modelData.name + "   ·   " + modelData.dir; color: "#e8e9ec"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12 }
                            MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true
                                onClicked: { Quickshell.execDetached(["xdg-open", modelData.path]); root.opened = false } }
                        }
                    }
                }

                // 3 Rendimiento (/proc)
                Column {
                    visible: root.tab === 3
                    x: 26; y: 26; width: parent.width - 52; spacing: 18
                    Repeater {
                        model: [ { n: "CPU", k: "cpu" }, { n: "RAM", k: "mem" } ]
                        delegate: Item {
                            required property var modelData
                            width: parent.width; height: 26
                            readonly property int val: modelData.k === "cpu" ? root.perf.cpu : root.perf.mem
                            Text { text: modelData.n; width: 40; color: "#a99bc4"; font.family: "JetBrains Mono"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                            Rectangle {
                                x: 48; width: parent.width - 110; height: 8; radius: 4; color: "#26ffffff"; anchors.verticalCenter: parent.verticalCenter
                                Rectangle { width: parent.width * val / 100; height: parent.height; radius: 4; color: val > 85 ? "#ff6b6b" : "#9d6bff"
                                    Behavior on width { NumberAnimation { duration: 400 } } }
                            }
                            Text { anchors.right: parent.right; text: val + "%"; color: "#ffffff"; font.family: "JetBrains Mono"; font.pixelSize: 12; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                        }
                    }
                    Row {
                        spacing: 8
                        Repeater {
                            model: [ { t: "Micrófono", on: root.perf.mic === 1 }, { t: "Cámara", on: root.perf.cam === 1 }, { t: "Escudo", on: root.perf.shield === 1 } ]
                            delegate: Rectangle {
                                required property var modelData
                                width: lbl.implicitWidth + 24; height: 28; radius: 14
                                color: modelData.on ? "#339d6bff" : "#14ffffff"
                                Text { id: lbl; anchors.centerIn: parent; text: modelData.t + (modelData.on ? " activo" : "")
                                    color: modelData.on ? "#c2a3ff" : "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 11 }
                            }
                        }
                    }
                }

                // 4 Notificaciones
                Item {
                    visible: root.tab === 4
                    anchors { left: parent.left; right: parent.right; top: parent.top; bottom: bar.top }
                    Text { visible: root.history.length === 0; anchors.centerIn: parent; text: "Sin notificaciones"; color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13 }
                    Column {
                        x: 22; y: 18; width: parent.width - 44; spacing: 6
                        Repeater {
                            model: root.history.slice(0, 3)
                            delegate: Rectangle {
                                required property var modelData
                                width: parent.width; height: 48; radius: 12; color: "#0fffffff"
                                Column {
                                    x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28
                                    Text { width: parent.width; text: modelData.title; elide: Text.ElideRight; color: "#ffffff"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    Text { width: parent.width; text: modelData.body; elide: Text.ElideRight; color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 10 }
                                }
                            }
                        }
                    }
                }

                // ---------- barra de pestanas ----------
                Rectangle {
                    id: bar
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 16
                    width: 222; height: 30; radius: 15; color: "#14ffffff"
                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Repeater {
                            model: [ "", "", "", "", "" ]
                            delegate: Rectangle {
                                required property string modelData
                                required property int index
                                width: root.tab === index ? 52 : 38; height: 24; radius: 12
                                color: root.tab === index ? "#9d6bff" : "transparent"
                                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                Text { anchors.centerIn: parent; text: modelData; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 13 }
                                MouseArea { anchors.fill: parent; onClicked: root.tab = index }
                            }
                        }
                    }
                }
            }
        }
    }

    // ecualizador animado
    component Eq: Row {
        id: eq
        property bool running: false
        spacing: 2
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                width: 3; radius: 1.5; color: "#9d6bff"
                anchors.verticalCenter: parent.verticalCenter
                height: 10
                SequentialAnimation on height {
                    running: eq.running
                    loops: Animation.Infinite
                    NumberAnimation { to: 16 - index * 2; duration: 280 + index * 60 }
                    NumberAnimation { to: 6; duration: 280 + index * 40 }
                }
            }
        }
    }
}
