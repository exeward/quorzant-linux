// Quorzant Linux - indicador en pantalla de volumen y brillo (Quickshell).
//   quickshell -p /usr/share/quorzant/shell/shell.qml ipc call osd show vol 70
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property string kind: "vol"
    property int level: 0
    property bool shown: false

    IpcHandler {
        target: "osd"
        function show(kind: string, value: int): void {
            root.kind = kind
            root.level = Math.max(0, Math.min(100, value))
            root.shown = true
            hide.restart()
        }
    }
    Timer { id: hide; interval: 1600; onTriggered: root.shown = false }

    readonly property string glyph: kind === "bri" ? "" : (kind === "mute" || level === 0) ? "" : level < 40 ? "" : ""

    PanelWindow {
        visible: root.shown || card.opacity > 0.01
        anchors { bottom: true }
        margins.bottom: 96
        implicitWidth: 300
        implicitHeight: 60
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qz-osd"
        mask: Region { }

        Rectangle {
            id: card
            anchors.fill: parent
            radius: 30
            color: "#e0170d2a"
            border.width: 1
            border.color: "#579d6bff"
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            Text {
                x: 26; anchors.verticalCenter: parent.verticalCenter
                text: root.glyph
                color: "#e8e9ec"
                font.family: "lucide"; font.pixelSize: 18
            }
            Rectangle {
                x: 62; anchors.verticalCenter: parent.verticalCenter
                width: 164; height: 6; radius: 3
                color: "#26ffffff"
                Rectangle {
                    width: parent.width * (root.kind === "mute" ? 0 : root.level) / 100
                    height: parent.height; radius: 3
                    color: "#9d6bff"
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
            }
            Text {
                anchors.right: parent.right; anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                text: root.kind === "mute" ? "—" : root.level + "%"
                color: "#f2f3f5"
                font.family: "JetBrains Mono"; font.pixelSize: 13; font.bold: true
            }
        }
    }
}
