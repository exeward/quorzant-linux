// Quorzant Linux - isla dinamica (Quickshell).
// Capsula al centro de la barra superior: en reposo muestra la hora y se expande con un
// resorte para mostrar volumen, musica (MPRIS) y notificaciones. Se lanza con:
//   quickshell -p /usr/share/quorzant/island/shell.qml
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.Notifications

ShellRoot {
    id: root

    // Estado de la isla: idle | volume | media | notification
    property string mode: "idle"
    property string noteTitle: ""
    property string noteBody: ""

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: (sink && sink.audio) ? sink.audio.volume : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property string trackTitle: player ? player.trackTitle : ""
    readonly property string trackArtist: player ? player.trackArtist : ""

    function show(newMode, ms) {
        mode = newMode
        hideTimer.interval = ms
        hideTimer.restart()
    }

    Timer {
        id: hideTimer
        onTriggered: root.mode = "idle"
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // El volumen se sigue solo si hay un sink por defecto
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    Connections {
        target: (root.sink && root.sink.audio) ? root.sink.audio : null
        function onVolumeChanged() { root.show("volume", 1600) }
        function onMutedChanged() { root.show("volume", 1600) }
    }

    Connections {
        target: root.player
        function onTrackTitleChanged() {
            if (root.trackTitle !== "") root.show("media", 4000)
        }
    }

    NotificationServer {
        id: notifications
        keepOnReload: false
        onNotification: notification => {
            notification.tracked = true
            root.noteTitle = notification.summary
            root.noteBody = notification.body
            root.show("notification", 5000)
        }
    }

    PanelWindow {
        id: win
        anchors.top: true
        margins.top: 6
        implicitWidth: 460
        implicitHeight: 90
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        // Solo la capsula recibe el mouse; el resto de la ventana es transparente y "no existe"
        mask: Region { item: island }

        Rectangle {
            id: island
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0

            width: root.mode === "notification" ? 400
                 : root.mode === "media"        ? 320
                 : root.mode === "volume"       ? 240
                 : 176
            height: root.mode === "notification" ? 68
                  : root.mode === "idle"         ? 30
                  : 44
            radius: Math.min(22, height / 2)

            color: "#f20c0c0f"
            border.width: 1
            border.color: "#2effffff"
            clip: true

            // Resorte con ligero rebote (mismo caracter que las animaciones de las ventanas)
            Behavior on width  { SpringAnimation { spring: 3.4; damping: 0.26; epsilon: 0.4 } }
            Behavior on height { SpringAnimation { spring: 3.4; damping: 0.26; epsilon: 0.4 } }

            // --- Reposo: hora ---
            Text {
                anchors.centerIn: parent
                text: Qt.formatDateTime(clock.date, "ddd dd MMM   HH:mm")
                color: "#ffffff"
                font.family: "JetBrains Mono"
                font.pixelSize: 12
                font.bold: true
                opacity: root.mode === "idle" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }

            // --- Volumen: icono + barra ---
            Row {
                anchors.centerIn: parent
                spacing: 12
                opacity: root.mode === "volume" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.muted ? "" : ""
                    color: "#ffffff"
                    font.family: "Symbols Nerd Font Mono"
                    font.pixelSize: 16
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 140
                    height: 5
                    radius: 3
                    color: "#33ffffff"
                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, root.volume))
                        height: parent.height
                        radius: 3
                        color: "#ffffff"
                        Behavior on width { NumberAnimation { duration: 120 } }
                    }
                }
            }

            // --- Musica: titulo y artista ---
            Column {
                anchors.centerIn: parent
                width: parent.width - 36
                spacing: 1
                opacity: root.mode === "media" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Text {
                    width: parent.width
                    text: root.trackTitle
                    color: "#ffffff"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 12
                    font.bold: true
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {
                    width: parent.width
                    text: root.trackArtist
                    color: "#a8a8b2"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // --- Notificacion: titulo y cuerpo ---
            Column {
                anchors.centerIn: parent
                width: parent.width - 40
                spacing: 3
                opacity: root.mode === "notification" ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                Text {
                    width: parent.width
                    text: root.noteTitle
                    color: "#ffffff"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 12
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: root.noteBody
                    color: "#c4c4cc"
                    font.family: "JetBrains Mono"
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }
    }
}
