// Quorzant Linux - dock con zoom estilo Apple (Quickshell).
// Iconos Papirus (GPL-3.0), animaciones con resorte, indicador de apps abiertas.
//   quickshell -p /usr/share/quorzant/dock/shell.qml
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property string icons: "file:///usr/share/icons/Papirus-Dark/64x64/apps/"
    readonly property var apps: [
        { name: "Terminal", icon: "kitty.svg",                    cmd: "kitty",           appId: "kitty" },
        { name: "Firefox",  icon: "org.mozilla.firefox.svg",      cmd: "firefox",         appId: "firefox" },
        { name: "Archivos", icon: "system-file-manager.svg",      cmd: "dolphin",         appId: "org.kde.dolphin" },
        { name: "Steam",    icon: "steam.svg",                    cmd: "sh -c 'command -v steam >/dev/null && exec steam; exec quorzant-control'", appId: "steam" },
        { name: "Tareas",   icon: "utilities-system-monitor.svg", cmd: "env QT_QUICK_BACKEND=software quickshell -n -p /usr/share/quorzant/taskmanager/shell.qml", appId: "quickshell" },
        { name: "Control",  icon: "security-high.svg",            cmd: "quorzant-control", appId: "org.quorzant.Control" },
        { name: "Ajustes",  icon: "preferences-system.svg",       cmd: "env QT_QUICK_BACKEND=software quickshell -n -p /usr/share/quorzant/settings/shell.qml", appId: "quickshell" }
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
                    readonly property real zoom: 1 + 0.75 * Math.exp(-(dist * dist) / (2 * 62 * 62))
                    property real bounce: 0

                    Image {
                        id: img
                        source: root.icons + cell.modelData.icon
                        sourceSize.width: 128
                        sourceSize.height: 128
                        width: 44
                        height: 44
                        smooth: true
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 130 - 12 - 44 - cell.bounce
                        transformOrigin: Item.Bottom
                        scale: cell.zoom
                        Behavior on scale { SpringAnimation { spring: 5; damping: 0.38; epsilon: 0.002 } }
                    }

                    // Nombre al pasar el mouse
                    Rectangle {
                        visible: cell.zoom > 1.35
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: img.y - 28 - (cell.zoom - 1) * 44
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
                        width: 4
                        height: 4
                        radius: 2
                        color: "#f2f2f5"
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
                            Quickshell.execDetached(["sh", "-c", cell.modelData.cmd])
                        }
                    }
                }
            }
        }
    }
}
