// Quorzant Linux - Menu de Inicio estilo Windows 11 (Quickshell).
// Ventana flotante de vidrio oscuro con borde violeta, buscador instantaneo, cuadricula de
// aplicaciones con iconos grandes y barra inferior (usuario, Configuracion, Energia).
// Parte del unico proceso de Quickshell. Se abre con:  quickshell ipc call startmenu toggle
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property bool opened: false
    property string query: ""
    property bool powerOpen: false
    property var results: []
    readonly property string user: Quickshell.env("USER") || "quorzant"

    function toggle() { opened = !opened }

    IpcHandler {
        target: "startmenu"
        function toggle(): void { root.opened = !root.opened }
    }

    function matches() {
        const q = root.query.trim().toLowerCase()
        const list = DesktopEntries.applications.values
        const out = []
        for (let i = 0; i < list.length; i++) {
            const e = list[i]
            if (e.noDisplay) continue
            const name = e.name || ""
            const hay = (name + " " + (e.genericName || "") + " " + (e.keywords ? e.keywords.join(" ") : "")).toLowerCase()
            if (q === "" || hay.indexOf(q) >= 0) out.push(e)
        }
        out.sort((a, b) => a.name.localeCompare(b.name))
        return out
    }

    onQueryChanged: results = matches()
    onOpenedChanged: {
        if (opened) {
            query = ""
            powerOpen = false
            results = matches()
        }
    }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); root.opened = false }

    PanelWindow {
        id: win
        visible: root.opened
        anchors { top: true; bottom: true; left: true; right: true }
        color: "#59000000"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qz-startmenu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        onVisibleChanged: if (visible) focusTimer.restart()
        Timer { id: focusTimer; interval: 60; onTriggered: search.forceActiveFocus() }

        // clic fuera de la tarjeta: cerrar
        MouseArea { anchors.fill: parent; onClicked: root.opened = false }

        Rectangle {
            id: card
            width: 880
            height: 600
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -40
            radius: 22
            color: "#e013111c"
            border.width: 2
            border.color: "#8b5cf6"
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }   // los clics dentro no cierran

            Column {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                // ---- buscador ----
                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 14
                    color: "#1b1828"
                    border.width: 1
                    border.color: search.activeFocus ? "#8b5cf6" : "#27223b"

                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: ""
                        color: "#9ca3af"
                        font.family: "Symbols Nerd Font Mono"
                        font.pixelSize: 15
                    }
                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 44
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f3f4f6"
                        selectionColor: "#8b5cf6"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 15
                        clip: true
                        onTextChanged: { root.query = text; grid.currentIndex = 0 }
                        Keys.onEscapePressed: root.opened = false
                        Keys.onReturnPressed: {
                            if (root.results.length > 0) { root.results[Math.max(0, grid.currentIndex)].execute(); root.opened = false }
                        }
                        Keys.onRightPressed: grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
                        Keys.onLeftPressed:  grid.currentIndex = Math.max(0, grid.currentIndex - 1)
                        Keys.onDownPressed:  grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 5)
                        Keys.onUpPressed:    grid.currentIndex = Math.max(0, grid.currentIndex - 5)
                        Text {
                            visible: search.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Buscar aplicaciones, ajustes y más"
                            color: "#6b7280"
                            font: search.font
                        }
                    }
                }

                // ---- cuadricula de aplicaciones ----
                GridView {
                    id: grid
                    width: parent.width
                    height: parent.height - 48 - 16 - 64 - 16
                    cellWidth: width / 5
                    cellHeight: 116
                    clip: true
                    model: root.results
                    currentIndex: 0
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Item {
                        id: tile
                        required property var modelData
                        required property int index
                        width: grid.cellWidth
                        height: grid.cellHeight
                        readonly property bool current: GridView.isCurrentItem

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: 14
                            color: tile.current || ma.containsMouse ? "#338b5cf6" : "transparent"
                            border.width: tile.current ? 1 : 0
                            border.color: "#8b5cf6"
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }
                        Image {
                            id: ic
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 14
                            width: 56
                            height: 56
                            sourceSize.width: 128
                            sourceSize.height: 128
                            smooth: true
                            source: "image://icon/" + (tile.modelData.icon || "application-x-executable")
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 78
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            text: tile.modelData.name
                            elide: Text.ElideRight
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: grid.currentIndex = tile.index
                            onClicked: { tile.modelData.execute(); root.opened = false }
                        }
                    }
                }

                // ---- barra inferior ----
                Rectangle { width: parent.width; height: 1; color: "#27223b" }
                Item {
                    width: parent.width
                    height: 46

                    Row {
                        spacing: 12
                        anchors.verticalCenter: parent.verticalCenter
                        Rectangle {
                            width: 38; height: 38; radius: 19
                            color: "#8b5cf6"
                            Text {
                                anchors.centerIn: parent
                                text: root.user.charAt(0).toUpperCase()
                                color: "#ffffff"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 17
                                font.bold: true
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.user
                            color: "#f3f4f6"
                            font.family: "JetBrains Mono"
                            font.pixelSize: 14
                        }
                    }

                    Row {
                        spacing: 10
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        Rectangle {
                            width: cfgText.implicitWidth + 32
                            height: 38
                            radius: 12
                            color: cfgMa.containsMouse ? "#338b5cf6" : "#1b1828"
                            border.width: 1
                            border.color: "#27223b"
                            Text {
                                id: cfgText
                                anchors.centerIn: parent
                                text: "   Configuración"
                                color: "#f3f4f6"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 12
                            }
                            MouseArea { id: cfgMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.run("quorzant-settings") }
                        }

                        Rectangle {
                            width: pwText.implicitWidth + 32
                            height: 38
                            radius: 12
                            color: root.powerOpen ? "#8b5cf6" : (pwMa.containsMouse ? "#338b5cf6" : "#1b1828")
                            border.width: 1
                            border.color: "#27223b"
                            Text {
                                id: pwText
                                anchors.centerIn: parent
                                text: "   Energía"
                                color: "#f3f4f6"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 12
                            }
                            MouseArea { id: pwMa; anchors.fill: parent; hoverEnabled: true; onClicked: root.powerOpen = !root.powerOpen }
                        }
                    }
                }
            }

            // ---- menu de energia (sobre el boton) ----
            Rectangle {
                visible: root.powerOpen
                width: 210
                height: powerCol.implicitHeight + 16
                radius: 14
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 84
                color: "#f20b0a12"
                border.width: 1
                border.color: "#8b5cf6"

                Column {
                    id: powerCol
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 2
                    Repeater {
                        model: [
                            { label: "Bloquear",      cmd: "hyprlock -c /usr/share/quorzant/hypr/hyprlock.conf" },
                            { label: "Suspender",     cmd: "systemctl suspend" },
                            { label: "Cerrar sesión", cmd: "hyprctl dispatch 'hl.dsp.exit()'" },
                            { label: "Reiniciar",     cmd: "systemctl reboot" },
                            { label: "Apagar",        cmd: "systemctl poweroff" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: powerCol.width
                            height: 34
                            radius: 9
                            color: pm.containsMouse ? "#338b5cf6" : "transparent"
                            Text {
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.label
                                color: "#f3f4f6"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 12
                            }
                            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: root.run(modelData.cmd) }
                        }
                    }
                }
            }
        }
    }
}
