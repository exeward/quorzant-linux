// Quorzant Linux - Menu de Inicio "Quorzant Violet" (Quickshell), dentro del unico proceso del dock.
// Centrado sobre el dock: buscador, Ancladas (6x2), Recientes (del sistema) y pie con usuario y energia.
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
    property var recents: []

    readonly property string user: Quickshell.env("USER") || "quorzant"
    readonly property string shownName: profile ? profile.displayName : user
    readonly property string avatarSrc: (profile && profile.avatar !== "") ? ("file://" + profile.avatar) : "file:///usr/share/quorzant/logo/quorzant-logo.png"
    readonly property string iconDir: "file:///usr/share/icons/Quorzant/scalable/apps/"

    function toggle() { opened = !opened }

    IpcHandler {
        target: "startmenu"
        function toggle(): void { root.opened = !root.opened }
    }

    // Apps ancladas: iconos propios del tema Quorzant; las de terceros usan su icono oficial
    readonly property var pinned: [
        { name: "Firefox",     file: "web-browser.svg",              cmd: "firefox" },
        { name: "Archivos",    file: "system-file-manager.svg",      cmd: "dolphin" },
        { name: "Terminal",    file: "utilities-terminal.svg",       cmd: "/usr/libexec/quorzant-terminal" },
        { name: "Tareas",      file: "utilities-system-monitor.svg", cmd: "quorzant-tasks" },
        { name: "Ajustes",     file: "preferences-system.svg",       cmd: "quorzant-settings" },
        { name: "Tienda",      file: "system-software-install.svg",  cmd: "sh -c 'command -v plasma-discover >/dev/null && exec plasma-discover || exec quorzant-control'" },
        { name: "Música",      file: "multimedia-audio-player.svg",  cmd: "sh -c 'command -v elisa >/dev/null && exec elisa || exec quorzant-control'" },
        { name: "Steam",       icon: "steam", id: "steam",                        cmd: "sh -c 'command -v steam >/dev/null && exec steam || exec quorzant-control'" },
        { name: "Imágenes",    file: "multimedia-photo-viewer.svg",  cmd: "sh -c 'command -v gwenview >/dev/null && exec gwenview || exec dolphin'" },
        { name: "Notas",       file: "accessories-text-editor.svg",  cmd: "sh -c 'command -v kate >/dev/null && exec kate || exec gedit'" },
        { name: "Calculadora", file: "accessories-calculator.svg",   cmd: "sh -c 'command -v kcalc >/dev/null && exec kcalc || exec gnome-calculator'" },
        { name: "Capturas",    file: "applets-screenshooter.svg",    cmd: "sh -c 'grim -g \"$(slurp)\" - | swappy -f -'" }
    ]

    function iconSrc(it) {
        if (it.file) return root.iconDir + it.file
        return "image://icon/" + (it.icon || "application-x-executable")
    }

    function installed(id) {
        const l = DesktopEntries.applications.values
        for (let i = 0; i < l.length; i++) if (l[i].id === id || l[i].id === id + ".desktop") return true
        return false
    }

    function matches() {
        const q = root.query.trim().toLowerCase()
        if (q === "") return root.pinned.filter(p => !p.id || root.installed(p.id))
        const list = DesktopEntries.applications.values
        const out = []
        for (let i = 0; i < list.length && out.length < 12; i++) {
            const e = list[i]
            if (e.noDisplay) continue
            const hay = ((e.name || "") + " " + (e.genericName || "") + " " + (e.keywords ? e.keywords.join(" ") : "")).toLowerCase()
            if (hay.indexOf(q) >= 0) out.push({ name: e.name, icon: e.icon || "application-x-executable", entry: e })
        }
        return out
    }

    onQueryChanged: results = matches()
    onOpenedChanged: if (opened) { query = ""; results = matches(); recentProc.running = true }

    function launch(item) {
        if (item.entry) item.entry.execute()
        else Quickshell.execDetached(["sh", "-c", item.cmd])
        opened = false
    }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); opened = false }

    // Recientes: salen del historial real del sistema (recently-used.xbel); si no hay, no se muestra la seccion
    Process {
        id: recentProc
        command: ["/usr/libexec/quorzant-recent"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n").filter(x => x !== "")
                root.recents = lines.map(p => {
                    const parts = p.split("/")
                    return { path: p, name: parts[parts.length - 1], dir: parts.length > 1 ? parts[parts.length - 2] : "" }
                })
            }
        }
    }

    PanelWindow {
        id: win
        visible: root.opened
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qz-startmenu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        onVisibleChanged: if (visible) focusTimer.restart()
        Timer { id: focusTimer; interval: 60; onTriggered: search.forceActiveFocus() }

        MouseArea { anchors.fill: parent; onClicked: root.opened = false }

        Rectangle {
            id: card
            width: 660
            height: col.implicitHeight + 36
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 96
            radius: 20
            color: "#e0170d2a"
            border.width: 1
            border.color: "#579d6bff"
            opacity: root.opened ? 1 : 0
            scale: root.opened ? 1 : 0.97
            transformOrigin: Item.Bottom
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            Column {
                id: col
                x: 18
                y: 18
                width: parent.width - 36
                spacing: 14

                // ---------- buscador ----------
                Rectangle {
                    width: parent.width
                    height: 44
                    radius: 12
                    color: "#14ffffff"
                    border.width: 1
                    border.color: search.activeFocus ? "#9d6bff" : "#0fffffff"
                    TextInput {
                        id: search
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f2f3f5"
                        selectionColor: "#9d6bff"
                        font.family: "Plus Jakarta Sans"; font.pixelSize: 14
                        clip: true
                        onTextChanged: { root.query = text; grid.currentIndex = 0 }
                        Keys.onEscapePressed: root.opened = false
                        Keys.onReturnPressed: if (root.results.length > 0) root.launch(root.results[Math.max(0, grid.currentIndex)])
                        Keys.onRightPressed: grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 1)
                        Keys.onLeftPressed:  grid.currentIndex = Math.max(0, grid.currentIndex - 1)
                        Keys.onDownPressed:  grid.currentIndex = Math.min(grid.count - 1, grid.currentIndex + 6)
                        Keys.onUpPressed:    grid.currentIndex = Math.max(0, grid.currentIndex - 6)
                        Text {
                            visible: search.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Buscar apps, archivos y ajustes…"
                            color: "#8a82a0"
                            font: search.font
                        }
                    }
                }

                // ---------- Ancladas / resultados ----------
                Text {
                    text: root.query.trim() === "" ? "Ancladas" : "Resultados"
                    color: "#a99bc4"
                    font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }

                GridView {
                    id: grid
                    width: parent.width
                    height: Math.max(1, Math.ceil(count / 6)) * 99
                    cellWidth: width / 6
                    cellHeight: 99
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
                            anchors.margins: 2
                            radius: 14
                            color: tile.current || ma.containsMouse ? "#1fffffff" : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }
                        }
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 11
                            width: 44; height: 44
                            sourceSize.width: 128; sourceSize.height: 128
                            smooth: true
                            source: root.iconSrc(tile.modelData)
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 66
                            width: parent.width - 8
                            horizontalAlignment: Text.AlignHCenter
                            text: tile.modelData.name
                            elide: Text.ElideRight
                            color: "#e8e9ec"
                            font.family: "Plus Jakarta Sans"; font.pixelSize: 12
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

                // ---------- Recientes (solo si el sistema tiene historial) ----------
                Text {
                    visible: root.query.trim() === "" && root.recents.length > 0
                    text: "Recientes"
                    color: "#a99bc4"
                    font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }
                Grid {
                    visible: root.query.trim() === "" && root.recents.length > 0
                    width: parent.width
                    columns: 2
                    spacing: 6
                    Repeater {
                        model: root.recents
                        delegate: Rectangle {
                            required property var modelData
                            width: (col.width - 6) / 2
                            height: 47
                            radius: 10
                            color: rm.containsMouse ? "#1fffffff" : "#0fffffff"
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Rectangle {
                                x: 12; anchors.verticalCenter: parent.verticalCenter
                                width: 26; height: 26; radius: 8
                                color: "#339d6bff"
                                Text {
                                    anchors.centerIn: parent
                                    text: ""
                                    color: "#c2a3ff"
                                    font.family: "lucide"; font.pixelSize: 14
                                }
                            }
                            Column {
                                x: 50; anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 62
                                Text {
                                    width: parent.width
                                    text: modelData.name; elide: Text.ElideRight
                                    color: "#f2f3f5"
                                    font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.Medium
                                }
                                Text {
                                    width: parent.width
                                    text: modelData.dir; elide: Text.ElideRight
                                    color: "#8a82a0"
                                    font.family: "Plus Jakarta Sans"; font.pixelSize: 11
                                }
                            }
                            MouseArea {
                                id: rm
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.run("xdg-open '" + modelData.path.replace(/'/g, "'\\''") + "'")
                            }
                        }
                    }
                }

                // ---------- pie: usuario y energia ----------
                Rectangle { width: parent.width; height: 1; color: "#14ffffff" }
                Item {
                    width: parent.width
                    height: 44

                    Image {
                        id: av
                        x: 0; anchors.verticalCenter: parent.verticalCenter
                        width: 32; height: 32
                        source: root.avatarSrc
                        onStatusChanged: if (status === Image.Error) source = "file:///usr/share/quorzant/logo/quorzant-logo.png"
                        sourceSize.width: 96; sourceSize.height: 96
                        smooth: true
                    }
                    Column {
                        x: 44; anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: root.shownName
                            color: "#f2f3f5"
                            font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.DemiBold
                        }
                        Text {
                            text: "Cuenta local"
                            color: "#8a82a0"
                            font.family: "Plus Jakarta Sans"; font.pixelSize: 11
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Repeater {
                            model: [
                                { g: "", tip: "Bloquear",  cmd: "/usr/libexec/quorzant-lock" },
                                { g: "", tip: "Reiniciar", cmd: "systemctl reboot" },
                                { g: "", tip: "Apagar",    cmd: "systemctl poweroff" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: 34; height: 34; radius: 10
                                color: pm.containsMouse ? "#2effffff" : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.g
                                    color: "#e8e9ec"
                                    font.family: "lucide"; font.pixelSize: 17
                                }
                                MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: root.run(modelData.cmd) }
                            }
                        }
                    }
                }
            }
        }
    }
}
