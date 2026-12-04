// Quorzant Linux - dock "Quorzant Violet" (Quickshell). Parte del unico proceso de Quickshell.
// Logo = menu de inicio, separador, apps; punto = abierta, barra violeta = activa.
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    signal startMenuRequested()

    readonly property string iconDir: "file:///usr/share/icons/Quorzant/scalable/apps/"
    readonly property var apps: [
        { name: "Navegador", icon: "web-browser.svg",             cmd: "firefox",           ids: ["firefox"] },
        { name: "Archivos",  icon: "system-file-manager.svg",     cmd: "dolphin",           ids: ["org.kde.dolphin"] },
        { name: "Terminal",  icon: "utilities-terminal.svg",      cmd: "/usr/libexec/quorzant-terminal", ids: ["kitty", "org.kde.konsole"] },
        { name: "Monitor",   icon: "utilities-system-monitor.svg", cmd: "quorzant-tasks",   ids: ["org.quorzant.Tasks"] },
        { name: "Ajustes",   icon: "preferences-system.svg",      cmd: "quorzant-settings", ids: ["org.quorzant.Settings"] },
        { name: "Musica",    icon: "multimedia-audio-player.svg", cmd: "sh -c 'command -v elisa >/dev/null && exec elisa || exec quorzant-control'", ids: ["org.kde.elisa"] },
        { name: "Tienda",    icon: "system-software-install.svg", cmd: "sh -c 'command -v plasma-discover >/dev/null && exec plasma-discover || exec quorzant-control'", ids: ["org.kde.discover"] }
    ]

    // Devuelve la ventana abierta de una app (o null)
    function findWindow(ids) {
        const list = ToplevelManager.toplevels.values
        for (let i = 0; i < list.length; i++) {
            if (ids.indexOf(list[i].appId) >= 0) return list[i]
        }
        return null
    }

    PanelWindow {
        id: win
        anchors { bottom: true; left: true; right: true }
        implicitHeight: 110
        margins.bottom: 8
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 76
        color: "transparent"
        WlrLayershell.namespace: "qz-dock"
        mask: Region { item: strip }

        Item {
            id: strip
            readonly property int tile: 52
            readonly property int gap: 6
            readonly property int pad: 8
            // logo + separador + apps
            width: pad * 2 + tile + gap + 1 + gap + root.apps.length * tile + (root.apps.length - 1) * gap
            height: 68
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom

            // Capsula de vidrio (el blur lo pone Hyprland)
            Rectangle {
                anchors.fill: parent
                radius: 20
                color: "#a8170d2a"
                border.width: 1
                border.color: "#579d6bff"
            }

            // Logo = Inicio
            Item {
                id: logoCell
                x: strip.pad
                y: strip.pad
                width: strip.tile
                height: strip.tile
                property bool hot: logoMouse.containsMouse

                Rectangle {
                    anchors.fill: parent
                    radius: 15
                    color: logoCell.hot ? "#33ffffff" : "#14ffffff"
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                Image {
                    anchors.centerIn: parent
                    source: "file:///usr/share/quorzant/logo/quorzant-logo.png"
                    sourceSize.width: 96
                    sourceSize.height: 96
                    width: 36
                    height: 36
                    smooth: true
                    scale: logoCell.hot ? 1.08 : 1.0
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    id: logoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: root.startMenuRequested()
                }
            }

            // Separador
            Rectangle {
                x: strip.pad + strip.tile + strip.gap
                y: (strip.height - 34) / 2
                width: 1
                height: 34
                color: "#2effffff"
            }

            Repeater {
                model: root.apps

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    x: strip.pad + strip.tile + strip.gap + 1 + strip.gap + index * (strip.tile + strip.gap)
                    y: strip.pad
                    width: strip.tile
                    height: strip.tile

                    readonly property var tl: root.findWindow(modelData.ids)
                    readonly property bool running: tl !== null
                    readonly property bool active: tl !== null && tl.activated
                    property bool hot: mouse.containsMouse

                    // Icono: sube 4px y crece 8% al pasar el mouse
                    Image {
                        id: img
                        source: root.iconDir + cell.modelData.icon
                        sourceSize.width: 128
                        sourceSize.height: 128
                        width: 44
                        height: 44
                        smooth: true
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 4 - (cell.hot ? 4 : 0)
                        scale: cell.hot ? 1.08 : 1.0
                        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    }

                    // Indicador: punto (abierta) o barra violeta (activa)
                    Rectangle {
                        visible: cell.running
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: strip.tile - 1
                        height: 4
                        width: cell.active ? 16 : 5
                        radius: 2
                        color: cell.active ? "#9d6bff" : "#8cffffff"
                        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }

                    // Nombre al pasar el mouse
                    Rectangle {
                        visible: cell.hot
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: -34
                        width: label.implicitWidth + 18
                        height: 24
                        radius: 9
                        color: "#f2170d2a"
                        border.width: 1
                        border.color: "#579d6bff"
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: cell.modelData.name
                            color: "#f2f3f5"
                            font.family: "Plus Jakarta Sans"
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (cell.tl) cell.tl.activate()
                            else Quickshell.execDetached(["sh", "-c", cell.modelData.cmd])
                        }
                    }
                }
            }
        }
    }
}
