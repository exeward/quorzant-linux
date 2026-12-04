// Quorzant Linux - menu de clic derecho del escritorio (Quickshell).
// Hyprland no tiene "escritorio" propio: una ventana de la capa de fondo, a pantalla completa,
// recibe el clic derecho sobre el fondo vacio (las ventanas van por encima) y muestra el menu.
//   quickshell -p /usr/share/quorzant/desktopmenu/shell.qml
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    PanelWindow {
        id: bg
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    menu.x = Math.min(mouse.x, bg.width - menu.width - 8)
                    menu.y = Math.min(mouse.y, bg.height - menu.height - 8)
                    menu.shown = true
                } else {
                    menu.shown = false
                }
            }
        }

        // Menu de vidrio con aparicion con resorte
        Rectangle {
            id: menu
            property bool shown: false

            width: 230
            height: items.implicitHeight + 16
            radius: 16
            color: "#eb0b0a12"
            border.width: 1
            border.color: "#44a78bfa"
            visible: opacity > 0.01
            opacity: shown ? 1 : 0
            scale: shown ? 1 : 0.92
            transformOrigin: Item.TopLeft

            Behavior on opacity { NumberAnimation { duration: 140 } }
            Behavior on scale   { SpringAnimation { spring: 4; damping: 0.3; epsilon: 0.002 } }

            Column {
                id: items
                anchors.fill: parent
                anchors.margins: 8
                spacing: 2

                Repeater {
                    model: [
                        { label: "Abrir terminal",         cmd: "/usr/libexec/quorzant-terminal" },
                        { label: "Archivos",               cmd: "dolphin" },
                        { label: "Lanzador de aplicaciones", cmd: "wofi -c /usr/share/quorzant/wofi/config -s /usr/share/quorzant/wofi/style.css" },
                        { label: "Captura de pantalla",    cmd: "sh -c 'grim -g \"$(slurp)\" - | wl-copy'" },
                        { label: "Administrador de tareas",    cmd: "env QT_QUICK_BACKEND=software quickshell -n -p /usr/share/quorzant/taskmanager/shell.qml" },
                        { label: "Bloquear pantalla",      cmd: "hyprlock -c /usr/share/quorzant/hypr/hyprlock.conf" },
                        { label: "Recargar escritorio",    cmd: "hyprctl reload" },
                        { label: "Ajustes del sistema",    cmd: "env QT_QUICK_BACKEND=software quickshell -n -p /usr/share/quorzant/settings/shell.qml" },
                        { label: "Apagar / reiniciar / salir", cmd: "wlogout -b 4" }
                    ]

                    delegate: Rectangle {
                        required property var modelData
                        width: items.width
                        height: 32
                        radius: 10
                        color: hover.containsMouse ? "#338b5cf6" : "transparent"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            text: modelData.label
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: hover
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                menu.shown = false
                                Quickshell.execDetached(["sh", "-c", modelData.cmd])
                            }
                        }
                    }
                }
            }
        }
    }
}
