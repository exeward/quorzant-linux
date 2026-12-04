// Quorzant Linux - dock con zoom estilo macOS (Quickshell). Parte del unico proceso de Quickshell.
// Iconos del tema del sistema (Tela violeta), indicador de apps abiertas.
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    signal startMenuRequested()

    readonly property var apps: [
        { name: "Inicio",   icon: "", iconFile: "/usr/share/quorzant/logo/quorzant-q.png", cmd: "@startmenu", appId: "quorzant-startmenu" },
        { name: "Terminal", icon: "kitty",                    cmd: "/usr/libexec/quorzant-terminal", appId: "kitty" },
        { name: "Firefox",  icon: "firefox",                  cmd: "firefox",         appId: "firefox" },
        { name: "Archivos", icon: "system-file-manager",      cmd: "dolphin",         appId: "org.kde.dolphin" },
        { name: "Steam",    icon: "steam",                    cmd: "sh -c 'command -v steam >/dev/null && exec steam; exec quorzant-control'", appId: "steam" },
        { name: "Tareas",   icon: "utilities-system-monitor", cmd: "quorzant-tasks",    appId: "org.quorzant.Tasks" },
        { name: "Ajustes",  icon: "preferences-system",       cmd: "quorzant-settings", appId: "org.quorzant.Settings" }
    ]

    function isRunning(appId) {
        const list = ToplevelManager.toplevels.values
        for (let i = 0; i < list.length; i++) {
            if (list[i].appId === appId) return true
        }
        return false
    }

    PanelWindow {
        id: win
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 130
        margins.bottom: 8
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 78
        color: "transparent"
        WlrLayershell.namespace: "qz-dock"
        mask: Region { item: strip }

        Item {
            id: strip
            readonly property int slot: 58
            width: root.apps.length * slot + 24
            height: 130
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom

            // Capsula de vidrio
            Rectangle {
                id: capsule
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                height: 62
                radius: 22
                color: "#d913111c"
                border.width: 1
                border.color: "#668b5cf6"
            }

            property real mx: -1000

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onPositionChanged: mouse => strip.mx = mouse.x
                onExited: strip.mx = -1000
            }

            Repeater {
                model: root.apps

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    x: 12 + index * strip.slot
                    width: strip.slot
                    height: 130
                    readonly property real cx: x + width / 2
                    readonly property real dist: Math.abs(strip.mx - cx)
                    readonly property real zoom: 1 + 0.22 * Math.exp(-(dist * dist) / (2 * 70 * 70))
                    property real bounce: 0

                    Image {
                        id: img
                        source: cell.modelData.iconFile ? ("file://" + cell.modelData.iconFile) : ("image://icon/" + cell.modelData.icon)
                        sourceSize.width: 128
                        sourceSize.height: 128
                        width: 44
                        height: 44
                        smooth: true
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 130 - 12 - 44 - cell.bounce
                        transformOrigin: Item.Bottom
                        scale: cell.zoom
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }

                    // Nombre al pasar el mouse
                    Rectangle {
                        visible: cell.zoom > 1.12
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: img.y - 30 - (cell.zoom - 1) * 44
                        width: label.implicitWidth + 16
                        height: 22
                        radius: 8
                        color: "#f213111c"
                        border.width: 1
                        border.color: "#668b5cf6"
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: cell.modelData.name
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"
                            font.pixelSize: 11
                        }
                    }

                    // Punto de "app abierta"
                    Rectangle {
                        visible: root.isRunning(cell.modelData.appId)
                        width: 5
                        height: 5
                        radius: 3
                        color: "#8b5cf6"
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 130 - 8
                    }

                    SequentialAnimation {
                        id: hop
                        NumberAnimation { target: cell; property: "bounce"; to: 22; duration: 140; easing.type: Easing.OutQuad }
                        NumberAnimation { target: cell; property: "bounce"; to: 0; duration: 380; easing.type: Easing.OutBounce }
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            hop.restart()
                            if (cell.modelData.cmd === "@startmenu") root.startMenuRequested()
                            else Quickshell.execDetached(["sh", "-c", cell.modelData.cmd])
                        }
                    }
                }
            }
        }
    }
}
