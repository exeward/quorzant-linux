// Quorzant Linux - menu de acoplar ventanas, estilo Windows 11 (Quickshell). Super + Z.
// Elegi una disposicion; el menu se cierra y quorzant-win acomoda la ventana activa
// respetando siempre la barra superior y el dock.
//   quickshell -n -p /usr/share/quorzant/snap/shell.qml
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    // [ etiqueta, accion, [ [x, y, w, h] fracciones de la pantalla ] ]
    readonly property var layouts: [
        { label: "Mitad izquierda",  act: "snap-left",  r: [0.0, 0.0, 0.5, 1.0] },
        { label: "Mitad derecha",    act: "snap-right", r: [0.5, 0.0, 0.5, 1.0] },
        { label: "Arriba izquierda", act: "snap-tl",    r: [0.0, 0.0, 0.5, 0.5] },
        { label: "Arriba derecha",   act: "snap-tr",    r: [0.5, 0.0, 0.5, 0.5] },
        { label: "Abajo izquierda",  act: "snap-bl",    r: [0.0, 0.5, 0.5, 0.5] },
        { label: "Abajo derecha",    act: "snap-br",    r: [0.5, 0.5, 0.5, 0.5] },
        { label: "Maximizar",        act: "max",        r: [0.0, 0.0, 1.0, 1.0] },
        { label: "Pantalla completa", act: "full",      r: [0.0, 0.0, 1.0, 1.0], full: true }
    ]

    function choose(act) {
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; /usr/libexec/quorzant-win " + act])
        Qt.quit()
    }

    PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#66000000"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qz-snap"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // clic fuera o Escape: cerrar
        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()
        }

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: 76
            width: row.implicitWidth + 32
            height: 108
            radius: 20
            color: "#f213111c"
            border.width: 1
            border.color: "#668b5cf6"
            opacity: 0
            scale: 0.96
            Component.onCompleted: { opacity = 1; scale = 1 }
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }   // no cerrar al hacer clic en la tarjeta

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 12

                Repeater {
                    model: root.layouts
                    delegate: Item {
                        id: tile
                        required property var modelData
                        width: 92
                        height: 80

                        Rectangle {
                            id: mini
                            width: 80; height: 50
                            anchors.horizontalCenter: parent.horizontalCenter
                            radius: 8
                            color: "#0b0a12"
                            border.width: 1
                            border.color: hov.containsMouse ? "#a855f7" : "#27223b"

                            Rectangle {
                                x: 3 + (mini.width - 6) * tile.modelData.r[0]
                                y: 3 + (mini.height - 6) * tile.modelData.r[1]
                                width: (mini.width - 6) * tile.modelData.r[2]
                                height: (mini.height - 6) * tile.modelData.r[3]
                                radius: 5
                                color: hov.containsMouse ? "#a855f7" : "#8b5cf6"
                                opacity: tile.modelData.full ? 0.55 : 0.9
                                border.width: tile.modelData.full ? 2 : 0
                                border.color: "#f3f4f6"
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            text: tile.modelData.label
                            color: hov.containsMouse ? "#f3f4f6" : "#9ca3af"
                            font.family: "JetBrains Mono"
                            font.pixelSize: 10
                        }
                        MouseArea {
                            id: hov
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.choose(tile.modelData.act)
                        }
                    }
                }
            }
        }
    }
}
