// Quorzant Linux - Isla dinamica en carrusel (Quickshell), dentro del unico proceso del dock.
// Capsula negra #07060D con borde degradado violeta. Tres vistas que se deslizan con la rueda del
// mouse, arrastrando, tocando los puntos o con  quickshell ipc call island next:
//   1. Resumen vivo: caratula + ecualizador, CPU/RAM con barra, icono Q con estado del escudo.
//   2. Multimedia completo: caratula grande, progreso y botones (Spotify o cualquier reproductor MPRIS).
//   3. Escudos y privacidad: Modo Blindado, microfono/camara y Centro de Control.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris

Scope {
    id: root

    property int page: 0
    property real pos: page
    Behavior on pos { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

    property int cpu: 0
    property int mem: 0
    property real memGB: 0
    property bool mic: false
    property bool cam: false
    property bool shield: false

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property bool playing: player ? player.isPlaying : false
    readonly property string title: player && player.trackTitle ? player.trackTitle : ""
    readonly property string artist: player && player.trackArtist ? player.trackArtist : ""
    readonly property string art: player && player.trackArtUrl ? String(player.trackArtUrl) : ""
    readonly property real progress: (player && player.length > 0) ? Math.max(0, Math.min(1, player.position / player.length)) : 0

    function go(n) { page = Math.max(0, Math.min(2, n)); backHome.restart() }
    function next() { go(page >= 2 ? 0 : page + 1) }

    IpcHandler {
        target: "island"
        function next(): void { root.next() }
        function toggle(): void { root.next() }
    }

    Process {
        id: sampler
        command: ["/usr/libexec/quorzant-stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/).map(Number)
                if (p.length >= 6) {
                    root.cpu = p[0]; root.mem = p[1]
                    root.mic = p[2] === 1; root.cam = p[3] === 1; root.shield = p[4] === 1
                    root.memGB = p[5] / 1024
                }
            }
        }
    }
    Timer {
        interval: 3000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!sampler.running) sampler.running = true
    }
    Timer { id: refreshLater; interval: 7000; onTriggered: sampler.running = true }
    Timer { id: backHome; interval: 15000; onTriggered: root.page = 0 }
    // el progreso del reproductor no se actualiza solo
    Timer {
        interval: 1000; running: root.playing; repeat: true
        onTriggered: if (root.player) root.player.positionChanged()
    }

    component Glyph: Text {
        font.family: "Symbols Nerd Font Mono"
        font.pixelSize: 14
        color: "#f3f4f6"
    }
    component Round: Rectangle {
        id: rb
        property string glyph: ""
        property bool primary: false
        signal clicked()
        width: 40; height: 40; radius: 20
        color: primary ? "#8b5cf6" : (m.containsMouse ? "#338b5cf6" : "#1b1828")
        Behavior on color { ColorAnimation { duration: 120 } }
        Glyph { anchors.centerIn: parent; text: rb.glyph; font.pixelSize: 14 }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: rb.clicked() }
    }

    PanelWindow {
        id: win
        anchors { top: true }
        margins.top: 44
        implicitWidth: 520
        implicitHeight: 300
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "qz-island"
        mask: Region { item: pill }

        Item {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: 460
            height: root.page === 0 ? 78 : (root.page === 1 ? 206 : 244)
            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // sombra ambiental suave
            Rectangle { anchors.fill: parent; anchors.margins: -12; radius: 36; color: "#0c8b5cf6" }
            Rectangle { anchors.fill: parent; anchors.margins: -6;  radius: 30; color: "#168b5cf6" }
            // borde degradado fino
            Rectangle {
                id: edge
                anchors.fill: parent
                radius: 26
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#8b5cf6" }
                    GradientStop { position: 1.0; color: "#a855f7" }
                }
            }
            Rectangle {
                id: body
                anchors.fill: parent
                anchors.margins: 1.5
                radius: 24.5
                color: "#07060d"
                clip: true

                // ---------- paginas ----------
                // 1. Resumen vivo
                Item {
                    id: p0
                    width: body.width; height: 78
                    x: (0 - root.pos) * body.width

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.top: parent.top
                        anchors.topMargin: 11
                        spacing: 10
                        RoundImg {
                            width: 40; height: 40
                            radiusPx: 10
                            ring: "#07060d"
                            source: root.art
                            visible: root.art !== ""
                        }
                        Rectangle {
                            visible: root.art === ""
                            width: 40; height: 40; radius: 10
                            color: "#1b1828"
                            Glyph { anchors.centerIn: parent; text: ""; color: "#8b5cf6"; font.pixelSize: 16 }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Text {
                                width: 108
                                elide: Text.ElideRight
                                text: root.title !== "" ? root.title : "Sin reproducción"
                                color: "#f3f4f6"
                                font.family: "Space Grotesk"; font.pixelSize: 12; font.bold: true
                            }
                            Text {
                                width: 108
                                elide: Text.ElideRight
                                text: root.artist !== "" ? root.artist : "Quorzant"
                                color: "#9ca3af"
                                font.family: "Space Grotesk"; font.pixelSize: 11
                            }
                        }
                        // ondas de ecualizador
                        Item {
                            width: 22; height: 22
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.playing
                            Repeater {
                                model: 4
                                delegate: Rectangle {
                                    id: bar
                                    required property int index
                                    property real h: 5
                                    x: index * 6
                                    width: 3; radius: 1.5
                                    height: h
                                    anchors.bottom: parent.bottom
                                    color: "#a78bfa"
                                    SequentialAnimation on h {
                                        loops: Animation.Infinite
                                        running: root.playing
                                        NumberAnimation { to: 20; duration: 260 + bar.index * 80; easing.type: Easing.InOutSine }
                                        NumberAnimation { to: 4;  duration: 300 + bar.index * 60; easing.type: Easing.InOutSine }
                                    }
                                }
                            }
                        }
                    }

                    // centro: CPU / RAM
                    Column {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.horizontalCenterOffset: 66
                        anchors.top: parent.top
                        anchors.topMargin: 20
                        spacing: 6
                        Text {
                            text: "CPU " + root.cpu + "% · RAM " + root.memGB.toFixed(1) + " GB"
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"; font.pixelSize: 11
                        }
                        Rectangle {
                            width: 130; height: 5; radius: 2.5
                            color: "#27223b"
                            Rectangle {
                                width: parent.width * Math.max(0.03, Math.min(1, root.cpu / 100))
                                height: parent.height; radius: 2.5
                                color: "#8b5cf6"
                                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                            }
                        }
                    }

                    // derecha: icono Q + estado
                    Item {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.top: parent.top
                        anchors.topMargin: 15
                        width: 34; height: 34
                        Image {
                            anchors.fill: parent
                            source: "file:///usr/share/quorzant/logo/quorzant-q.png"
                            sourceSize.width: 96; sourceSize.height: 96
                            smooth: true
                        }
                        Rectangle {
                            width: 10; height: 10; radius: 5
                            anchors.right: parent.right; anchors.bottom: parent.bottom
                            anchors.rightMargin: -2; anchors.bottomMargin: -2
                            color: root.shield ? "#4ade80" : "#4ade80"
                            border.width: 2
                            border.color: "#07060d"
                        }
                    }
                    TapHandler { onTapped: root.go(1) }
                }

                // 2. Multimedia completo
                Item {
                    id: p1
                    width: body.width; height: 206
                    x: (1 - root.pos) * body.width

                    RoundImg {
                        x: 20; y: 20
                        width: 112; height: 112
                        radiusPx: 18
                        ring: "#07060d"
                        source: root.art
                        visible: root.art !== ""
                    }
                    Rectangle {
                        visible: root.art === ""
                        x: 20; y: 20; width: 112; height: 112; radius: 18
                        color: "#1b1828"
                        Glyph { anchors.centerIn: parent; text: ""; color: "#8b5cf6"; font.pixelSize: 38 }
                    }
                    Column {
                        x: 150; y: 22
                        width: parent.width - 150 - 20
                        spacing: 3
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: root.title !== "" ? root.title : "Sin reproducción"
                            color: "#f3f4f6"
                            font.family: "Space Grotesk"; font.pixelSize: 17; font.bold: true
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: root.artist !== "" ? root.artist : "Abrí Spotify o cualquier reproductor"
                            color: "#9ca3af"
                            font.family: "Space Grotesk"; font.pixelSize: 13
                        }
                    }
                    Rectangle {
                        x: 150; y: 86
                        width: parent.width - 150 - 20; height: 5; radius: 2.5
                        color: "#27223b"
                        Rectangle {
                            width: parent.width * root.progress
                            height: parent.height; radius: 2.5
                            color: "#8b5cf6"
                        }
                    }
                    Row {
                        x: 150; y: 104
                        spacing: 12
                        Round { glyph: ""; onClicked: if (root.player) root.player.previous() }
                        Round { glyph: root.playing ? "" : ""; primary: true; width: 48; height: 48; radius: 24
                                onClicked: if (root.player) root.player.togglePlaying() }
                        Round { glyph: ""; onClicked: if (root.player) root.player.next() }
                    }
                }

                // 3. Escudos y privacidad
                Item {
                    id: p2
                    width: body.width; height: 244
                    x: (2 - root.pos) * body.width

                    Column {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 12
                        Row {
                            spacing: 8
                            Glyph { text: ""; color: root.shield ? "#4ade80" : "#a78bfa" }
                            Text {
                                text: root.shield ? "Escudos Quorzant · Modo Blindado activo" : "Escudos Quorzant · Protección estándar"
                                color: "#f3f4f6"
                                font.family: "Space Grotesk"; font.pixelSize: 14; font.bold: true
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 46; radius: 14
                            color: "#13111c"
                            border.width: 1
                            border.color: root.shield ? "#4ade80" : "#27223b"
                            Text {
                                x: 14; anchors.verticalCenter: parent.verticalCenter
                                text: "Modo Blindado"
                                color: "#f3f4f6"
                                font.family: "Space Grotesk"; font.pixelSize: 13
                            }
                            Rectangle {
                                anchors.right: parent.right; anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: 44; height: 24; radius: 12
                                color: root.shield ? "#8b5cf6" : "#27223b"
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Rectangle {
                                    width: 18; height: 18; radius: 9; y: 3
                                    x: root.shield ? 23 : 3
                                    color: "#f3f4f6"
                                    Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { Quickshell.execDetached(["/usr/libexec/quorzant-shield", "toggle"]); refreshLater.restart() }
                            }
                        }
                        Row {
                            width: parent.width
                            spacing: 10
                            Rectangle {
                                width: (parent.width - 10) / 2; height: 40; radius: 12
                                color: "#13111c"; border.width: 1; border.color: "#27223b"
                                Row {
                                    anchors.centerIn: parent; spacing: 8
                                    Glyph { text: ""; color: root.mic ? "#f87171" : "#6b7280" }
                                    Text { text: root.mic ? "Micrófono en uso" : "Micrófono libre"; color: "#f3f4f6"
                                           font.family: "Space Grotesk"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                                }
                            }
                            Rectangle {
                                width: (parent.width - 10) / 2; height: 40; radius: 12
                                color: "#13111c"; border.width: 1; border.color: "#27223b"
                                Row {
                                    anchors.centerIn: parent; spacing: 8
                                    Glyph { text: ""; color: root.cam ? "#fb923c" : "#6b7280" }
                                    Text { text: root.cam ? "Cámara en uso" : "Cámara libre"; color: "#f3f4f6"
                                           font.family: "Space Grotesk"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                                }
                            }
                        }
                        Rectangle {
                            width: parent.width; height: 38; radius: 12
                            color: cc.containsMouse ? "#338b5cf6" : "#13111c"
                            border.width: 1; border.color: "#27223b"
                            Text {
                                anchors.centerIn: parent
                                text: "   Centro de control"
                                color: "#f3f4f6"
                                font.family: "Space Grotesk"; font.pixelSize: 13
                            }
                            MouseArea {
                                id: cc; anchors.fill: parent; hoverEnabled: true
                                onClicked: Quickshell.execDetached(["swaync-client", "-t", "-sw"])
                            }
                        }
                    }
                }

                // ---------- puntos indicadores ----------
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    spacing: 7
                    Repeater {
                        model: 3
                        delegate: Rectangle {
                            required property int index
                            width: root.page === index ? 16 : 6; height: 6; radius: 3
                            color: root.page === index ? "#a855f7" : "#3b3358"
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            MouseArea { anchors.fill: parent; anchors.margins: -5; onClicked: root.go(index) }
                        }
                    }
                }

                // ---------- gestos: rueda y arrastre ----------
                WheelHandler {
                    onWheel: event => {
                        const d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                        if (d < 0) root.go(root.page + 1); else if (d > 0) root.go(root.page - 1)
                    }
                }
                DragHandler {
                    target: null
                    yAxis.enabled: false
                    onActiveChanged: {
                        if (!active) {
                            if (translation.x < -40) root.go(root.page + 1)
                            else if (translation.x > 40) root.go(root.page - 1)
                        }
                    }
                }
            }
        }
    }
}
