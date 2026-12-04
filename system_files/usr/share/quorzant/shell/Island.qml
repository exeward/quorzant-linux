// Quorzant Linux - isla dinamica (Quickshell), dentro del mismo proceso que el dock.
// En reposo: pildora con el estado del escudo y la actividad en vivo (musica o CPU/RAM).
// Al pasar el mouse o hacer clic se expande (180 ms): controles multimedia, Modo Blindado,
// microfono/camara y acceso al Centro de Control.   quickshell ipc call island toggle
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

Scope {
    id: root

    property bool pinned: false
    property bool hov: false
    readonly property bool expanded: pinned || hov

    property int cpu: 0
    property int mem: 0
    property bool mic: false
    property bool cam: false
    property bool shield: false

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property bool playing: player ? player.isPlaying : false
    readonly property string title: player ? player.trackTitle : ""
    readonly property string artist: player ? player.trackArtist : ""

    IpcHandler {
        target: "island"
        function toggle(): void { root.pinned = !root.pinned }
    }

    Process {
        id: sampler
        command: ["/usr/libexec/quorzant-stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/).map(Number)
                if (p.length >= 5) {
                    root.cpu = p[0]; root.mem = p[1]
                    root.mic = p[2] === 1; root.cam = p[3] === 1; root.shield = p[4] === 1
                }
            }
        }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!sampler.running) sampler.running = true
    }
    Timer { id: refreshLater; interval: 7000; onTriggered: sampler.running = true }
    Timer { id: collapse; interval: 350; onTriggered: root.hov = false }

    component Glyph: Text {
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: 14
        color: "#f3f4f6"
    }

    PanelWindow {
        id: win
        anchors { top: true }
        margins.top: 44
        implicitWidth: 500
        implicitHeight: 200
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "qz-island"
        mask: Region { item: pill }

        Rectangle {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: root.expanded ? 460 : 290
            height: root.expanded ? 178 : 34
            radius: root.expanded ? 24 : 17
            color: "#eb13111c"
            border.width: 1
            border.color: root.expanded ? "#8b5cf6" : "#668b5cf6"
            clip: true
            Behavior on width  { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            HoverHandler {
                onHoveredChanged: { if (hovered) { collapse.stop(); root.hov = true } else collapse.restart() }
            }

            // ---------- reposo ----------
            Row {
                id: idle
                anchors.centerIn: parent
                spacing: 9
                opacity: root.expanded ? 0 : 1
                visible: opacity > 0.02
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Glyph { text: ""; color: root.shield ? "#4ade80" : "#a78bfa"; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, 190)
                    elide: Text.ElideRight
                    text: root.playing && root.title !== "" ? ("♪  " + root.title) : ("CPU " + root.cpu + "%   RAM " + root.mem + "%")
                    color: "#f3f4f6"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                }
                Glyph { visible: root.mic; text: ""; color: "#f87171"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                Glyph { visible: root.cam; text: ""; color: "#fb923c"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                anchors.fill: parent
                visible: !root.expanded
                onClicked: root.pinned = true
            }

            // ---------- expandida ----------
            Column {
                id: full
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10
                opacity: root.expanded ? 1 : 0
                visible: opacity > 0.02
                Behavior on opacity { NumberAnimation { duration: 140 } }

                // encabezado: escudo + microfono / camara
                Item {
                    width: parent.width
                    height: 24
                    Row {
                        spacing: 8
                        anchors.verticalCenter: parent.verticalCenter
                        Glyph { text: ""; color: root.shield ? "#4ade80" : "#a78bfa" }
                        Text {
                            text: root.shield ? "Escudo Quorzant · Modo Blindado activo" : "Escudo Quorzant · Protección estándar"
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"; font.pixelSize: 12; font.bold: true
                        }
                    }
                    Row {
                        spacing: 10
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        Glyph { text: ""; color: root.mic ? "#f87171" : "#6b7280"; font.pixelSize: 13 }
                        Glyph { text: ""; color: root.cam ? "#fb923c" : "#6b7280"; font.pixelSize: 13 }
                        Glyph {
                            text: root.pinned ? "" : ""
                            color: root.pinned ? "#a855f7" : "#6b7280"
                            font.pixelSize: 12
                            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.pinned = !root.pinned }
                        }
                    }
                }

                // multimedia
                Rectangle {
                    width: parent.width
                    height: 56
                    radius: 14
                    color: "#1b1828"
                    border.width: 1
                    border.color: "#27223b"

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 170
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: root.player ? (root.title !== "" ? root.title : "Reproduciendo") : "Sin reproducción"
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"; font.pixelSize: 12; font.bold: true
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: root.player ? root.artist : "CPU " + root.cpu + "%  ·  RAM " + root.mem + "%"
                            color: "#9ca3af"
                            font.family: "JetBrains Mono"; font.pixelSize: 11
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: [
                                { g: "", act: "prev" },
                                { g: "", act: "play" },
                                { g: "", act: "next" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: 38; height: 38; radius: 19
                                color: modelData.act === "play" ? "#8b5cf6" : (bm.containsMouse ? "#338b5cf6" : "transparent")
                                Glyph {
                                    anchors.centerIn: parent
                                    text: (modelData.act === "play" && root.playing) ? "" : modelData.g
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    id: bm
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: {
                                        if (!root.player) return
                                        if (modelData.act === "prev") root.player.previous()
                                        else if (modelData.act === "next") root.player.next()
                                        else root.player.togglePlaying()
                                    }
                                }
                            }
                        }
                    }
                }

                // Modo Blindado + Centro de Control
                Row {
                    width: parent.width
                    spacing: 10
                    Rectangle {
                        width: (parent.width - 10) / 2
                        height: 40
                        radius: 12
                        color: "#1b1828"
                        border.width: 1
                        border.color: root.shield ? "#4ade80" : "#27223b"
                        Text {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Modo Blindado"
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"; font.pixelSize: 12
                        }
                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40; height: 22; radius: 11
                            color: root.shield ? "#8b5cf6" : "#27223b"
                            Behavior on color { ColorAnimation { duration: 140 } }
                            Rectangle {
                                width: 16; height: 16; radius: 8
                                y: 3
                                x: root.shield ? 21 : 3
                                color: "#f3f4f6"
                                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { Quickshell.execDetached(["/usr/libexec/quorzant-shield", "toggle"]); refreshLater.restart() }
                        }
                    }
                    Rectangle {
                        width: (parent.width - 10) / 2
                        height: 40
                        radius: 12
                        color: cc.containsMouse ? "#338b5cf6" : "#1b1828"
                        border.width: 1
                        border.color: "#27223b"
                        Text {
                            anchors.centerIn: parent
                            text: "   Centro de control"
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"; font.pixelSize: 12
                        }
                        MouseArea {
                            id: cc
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: { Quickshell.execDetached(["swaync-client", "-t", "-sw"]); root.pinned = false; root.hov = false }
                        }
                    }
                }
            }
        }
    }
}
