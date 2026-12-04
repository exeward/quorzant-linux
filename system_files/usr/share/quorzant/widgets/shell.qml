// Quorzant Linux - widgets del escritorio (Quickshell): reloj y uso del sistema.
// Viven en la capa de fondo, a la derecha, por debajo de las ventanas.
//   quickshell -p /usr/share/quorzant/widgets/shell.qml
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property real cpu: 0
    property real mem: 0
    property real memMB: 0
    property real disk: 0
    property real rx: 0
    property real tx: 0

    SystemClock { id: clock; precision: SystemClock.Seconds }

    Process {
        id: sampler
        command: ["/usr/libexec/quorzant-sysstat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/).map(Number)
                if (p.length >= 6) {
                    root.cpu = p[0]; root.mem = p[1]; root.memMB = p[2]
                    root.disk = p[3]; root.rx = p[4]; root.tx = p[5]
                }
            }
        }
    }
    Timer {
        interval: 1500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: if (!sampler.running) sampler.running = true
    }

    component Card: Rectangle {
        radius: 18
        color: "#d90b0a12"
        border.width: 1
        border.color: "#44a78bfa"
    }

    component Metric: Item {
        property string label: ""
        property string value: ""
        property real fraction: 0
        width: parent ? parent.width : 200
        height: 36
        Text {
            text: parent.label
            color: "#d1d5db"
            font.family: "JetBrains Mono"; font.pixelSize: 12
            anchors.left: parent.left
            anchors.top: parent.top
        }
        Text {
            text: parent.value
            color: "#f3f4f6"
            font.family: "JetBrains Mono"; font.pixelSize: 12; font.bold: true
            anchors.right: parent.right
            anchors.top: parent.top
        }
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: 8; radius: 4
            color: "#2a1d4d"
            Rectangle {
                height: parent.height; radius: 4
                width: parent.width * Math.max(0.02, Math.min(1, parent.parent.fraction))
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#6d28d9" }
                    GradientStop { position: 1.0; color: "#c4b5fd" }
                }
                Behavior on width { SpringAnimation { spring: 3; damping: 0.4; epsilon: 0.5 } }
            }
        }
    }

    PanelWindow {
        id: win
        anchors { top: true; right: true }
        margins.top: 56
        margins.right: 20
        implicitWidth: 300
        implicitHeight: col.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "qz-widgets"

        Column {
            id: col
            width: parent.width
            spacing: 14

            Card {
                width: parent.width
                height: 120
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 22
                    anchors.top: parent.top; anchors.topMargin: 14
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: "#ffffff"
                    font.family: "JetBrains Mono"; font.pixelSize: 54; font.weight: Font.Light
                }
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 24
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 18
                    text: Qt.formatDateTime(clock.date, "dddd, d 'de' MMMM")
                    color: "#9ca3af"
                    font.family: "JetBrains Mono"; font.pixelSize: 13
                }
            }

            Card {
                width: parent.width
                height: sys.implicitHeight + 40
                Column {
                    id: sys
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12
                    Text {
                        text: "Uso del sistema"
                        color: "#f3f4f6"
                        font.family: "JetBrains Mono"; font.pixelSize: 14; font.bold: true
                    }
                    Metric { label: "CPU";   value: Math.round(root.cpu) + "%";  fraction: root.cpu / 100 }
                    Metric { label: "RAM";   value: Math.round(root.mem) + "%  (" + (root.memMB / 1024).toFixed(1) + " GB)"; fraction: root.mem / 100 }
                    Metric { label: "Disco"; value: Math.round(root.disk) + "%"; fraction: root.disk / 100 }
                }
            }

            Card {
                width: parent.width
                height: net.implicitHeight + 40
                Column {
                    id: net
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 8
                    Text {
                        text: "Red"
                        color: "#f3f4f6"
                        font.family: "JetBrains Mono"; font.pixelSize: 14; font.bold: true
                    }
                    Row {
                        spacing: 8
                        Text { text: "↓"; color: "#a78bfa"; font.pixelSize: 14 }
                        Text { text: "Descarga  " + root.rx + " KB/s"; color: "#d1d5db"; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    }
                    Row {
                        spacing: 8
                        Text { text: "↑"; color: "#a78bfa"; font.pixelSize: 14 }
                        Text { text: "Subida     " + root.tx + " KB/s"; color: "#d1d5db"; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
}
