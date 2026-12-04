// Quorzant Linux - Menu de Inicio (Quickshell), dentro del unico proceso del dock.
// Estructura: cabecera (avatar + nombre en Plus Jakarta Sans, insignia a la derecha), buscador,
// cuadricula central 3x3 de tarjetas #181526 y pie con Apagar / Reiniciar / Suspender.
// Se abre con:  quickshell -p /usr/share/quorzant/shell/shell.qml ipc call startmenu toggle
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property var profile: null
    property bool opened: false
    property string query: ""
    property var results: []

    readonly property string user: Quickshell.env("USER") || "quorzant"
    readonly property string shownName: profile ? profile.displayName : user
    readonly property string shownColor: profile ? profile.nameColor : "#f3f4f6"
    readonly property string shownStatus: profile ? profile.status : "En línea"
    readonly property string shownBadge: profile ? profile.badge : "Zero Telemetry"
    readonly property string avatarSrc: (profile && profile.avatar !== "") ? ("file://" + profile.avatar) : ""

    function toggle() { opened = !opened }

    IpcHandler {
        target: "startmenu"
        function toggle(): void { root.opened = !root.opened }
    }

    // aplicaciones fijas de la cuadricula inicial
    readonly property var pinned: [
        { name: "Terminal",      icon: "utilities-terminal",       cmd: "/usr/libexec/quorzant-terminal" },
        { name: "Explorador",    icon: "system-file-manager",      cmd: "dolphin" },
        { name: "Navegador",     icon: "firefox",                  cmd: "firefox" },
        { name: "Configuración", icon: "preferences-system",       cmd: "quorzant-settings" },
        { name: "Procesos",      icon: "utilities-system-monitor", cmd: "quorzant-tasks" },
        { name: "Música",        icon: "spotify",                  cmd: "sh -c 'command -v spotify >/dev/null && exec spotify; flatpak run com.spotify.Client || exec plasma-discover'" },
        { name: "Steam",         icon: "steam",                    cmd: "sh -c 'command -v steam >/dev/null && exec steam; exec quorzant-control'" },
        { name: "Quorzant Control", icon: "security-high",         cmd: "quorzant-control" },
        { name: "Software",      icon: "plasmadiscover",           cmd: "plasma-discover" }
    ]

    function matches() {
        const q = root.query.trim().toLowerCase()
        if (q === "") return root.pinned
        const list = DesktopEntries.applications.values
        const out = []
        for (let i = 0; i < list.length && out.length < 9; i++) {
            const e = list[i]
            if (e.noDisplay) continue
            const hay = ((e.name || "") + " " + (e.genericName || "") + " " + (e.keywords ? e.keywords.join(" ") : "")).toLowerCase()
            if (hay.indexOf(q) >= 0) out.push({ name: e.name, icon: e.icon || "application-x-executable", entry: e })
        }
        return out
    }

    onQueryChanged: results = matches()
    onOpenedChanged: if (opened) { query = ""; results = matches() }

    function launch(item) {
        if (item.entry) item.entry.execute()
        else Quickshell.execDetached(["sh", "-c", item.cmd])
        opened = false
    }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); opened = false }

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

        MouseArea { anchors.fill: parent; onClicked: root.opened = false }

        Rectangle {
            id: card
            width: 560
            height: 700
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -30
            radius: 26
            color: "#ec0b0a12"
            border.width: 2
            border.color: "#8b5cf6"
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            Column {
                anchors.fill: parent
                anchors.margins: 26
                spacing: 18

                // ---------- cabecera ----------
                Item {
                    width: parent.width
                    height: 60

                    Row {
                        spacing: 14
                        anchors.verticalCenter: parent.verticalCenter
                        Item {
                            width: 56; height: 56
                            RoundImg {
                                anchors.fill: parent
                                radiusPx: 28
                                ring: "#0b0a12"
                                outline: "#8b5cf6"
                                outlineW: 2
                                source: root.avatarSrc
                                visible: root.avatarSrc !== ""
                            }
                            Rectangle {
                                visible: root.avatarSrc === ""
                                anchors.fill: parent
                                radius: 28
                                color: "#8b5cf6"
                                Text {
                                    anchors.centerIn: parent
                                    text: root.shownName.charAt(0).toUpperCase()
                                    color: "#ffffff"
                                    font.family: "Plus Jakarta Sans"; font.pixelSize: 24; font.bold: true
                                }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.shownName
                            color: root.shownColor
                            font.family: "Plus Jakarta Sans"; font.pixelSize: 26; font.bold: true
                        }
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: lbl.implicitWidth + 8 + 7 + 28
                        height: 32
                        radius: 16
                        color: "#1b1828"
                        border.width: 1
                        border.color: "#27223b"
                        Row {
                            id: badgeText
                            anchors.centerIn: parent
                            spacing: 7
                            Rectangle { id: dot; width: 8; height: 8; radius: 4; color: "#4ade80"; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                id: lbl
                                text: root.shownStatus !== "" ? root.shownStatus + " · " + root.shownBadge : root.shownBadge
                                color: "#d1d5db"
                                font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                            }
                        }
                    }
                }

                // ---------- buscador ----------
                Rectangle {
                    width: parent.width
                    height: 50
                    radius: 16
                    color: "#181526"
                    border.width: 1
                    border.color: search.activeFocus ? "#8b5cf6" : "#27223b"
                    Text {
                        x: 18; anchors.verticalCenter: parent.verticalCenter
                        text: ""; color: "#9ca3af"
                        font.family: "Symbols Nerd Font Mono"; font.pixelSize: 15
                    }
                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 46
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f3f4f6"
                        selectionColor: "#8b5cf6"
                        font.family: "Plus Jakarta Sans"; font.pixelSize: 15
                        clip: true
                        onTextChanged: { root.query = text; grid.currentIndex = 0 }
                        Keys.onEscapePressed: root.opened = false
                        Keys.onReturnPressed: if (root.results.length > 0) root.launch(root.results[Math.max(0, grid.currentIndex)])
                        Keys.onRightPressed: grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
                        Keys.onLeftPressed:  grid.currentIndex = Math.max(0, grid.currentIndex - 1)
                        Keys.onDownPressed:  grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 3)
                        Keys.onUpPressed:    grid.currentIndex = Math.max(0, grid.currentIndex - 3)
                        Text {
                            visible: search.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Buscar aplicaciones..."
                            color: "#6b7280"
                            font: search.font
                        }
                    }
                }

                // ---------- cuadricula 3x3 ----------
                GridView {
                    id: grid
                    width: parent.width
                    height: 3 * 142
                    cellWidth: width / 3
                    cellHeight: 142
                    interactive: false
                    model: root.results
                    currentIndex: 0

                    delegate: Item {
                        id: tile
                        required property var modelData
                        required property int index
                        width: grid.cellWidth
                        height: grid.cellHeight
                        readonly property bool current: GridView.isCurrentItem

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 18
                            color: tile.current || ma.containsMouse ? "#2a2145" : "#181526"
                            border.width: tile.current ? 1 : 0
                            border.color: "#8b5cf6"
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 24
                            width: 64; height: 64
                            sourceSize.width: 128; sourceSize.height: 128
                            smooth: true
                            source: "image://icon/" + (tile.modelData.icon || "application-x-executable")
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 100
                            width: parent.width - 24
                            horizontalAlignment: Text.AlignHCenter
                            text: tile.modelData.name
                            elide: Text.ElideRight
                            color: "#f3f4f6"
                            font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.Medium
                        }
                        MouseArea {
                            id: ma
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: grid.currentIndex = tile.index
                            onClicked: root.launch(tile.modelData)
                        }
                    }
                }

                // ---------- pie: Apagar / Reiniciar / Suspender ----------
                Row {
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: [
                            { g: "", label: "Apagar",    cmd: "systemctl poweroff" },
                            { g: "", label: "Reiniciar", cmd: "systemctl reboot" },
                            { g: "", label: "Suspender", cmd: "systemctl suspend" }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: (parent.width - 24) / 3
                            height: 74
                            radius: 18
                            color: pm.containsMouse ? "#2a2145" : "#181526"
                            border.width: 1
                            border.color: pm.containsMouse ? "#8b5cf6" : "#27223b"
                            Behavior on color { ColorAnimation { duration: 100 } }
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.g
                                    color: "#f3f4f6"
                                    font.family: "Symbols Nerd Font Mono"; font.pixelSize: 20
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.label
                                    color: "#d1d5db"
                                    font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                                }
                            }
                            MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: root.run(modelData.cmd) }
                        }
                    }
                }
            }
        }
    }
}
