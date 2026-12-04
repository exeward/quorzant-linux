// Quorzant Linux - selector de ventanas Alt+Tab (Quickshell). Tarjetas con icono y titulo de las ventanas abiertas.
// Alt+Tab llama a "next"; al soltar Alt se llama a "commit" y se activa la ventana elegida.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property bool shown: false
    property int current: 0
    property var wins: []

    function snapshot() {
        const l = ToplevelManager.toplevels.values
        const out = []
        for (let i = 0; i < l.length; i++) out.push(l[i])
        return out
    }

    IpcHandler {
        target: "switcher"
        function next(): void {
            if (!root.shown) {
                root.wins = root.snapshot()
                if (root.wins.length < 2) return
                let act = 0
                for (let i = 0; i < root.wins.length; i++) if (root.wins[i].activated) act = i
                root.current = act
                root.shown = true
            }
            root.current = (root.current + 1) % root.wins.length
        }
        function commit(): void {
            if (!root.shown) return
            root.shown = false
            const w = root.wins[root.current]
            if (w) w.activate()
        }
    }

    readonly property string iconDir: "file:///usr/share/icons/Quorzant/scalable/apps/"

    // Iconos propios del tema para las apps del sistema; el resto usa su icono oficial
    function iconFor(w) {
        const id = (w.appId || "").toLowerCase()
        if (/konsole|kitty|foot|terminal/.test(id)) return iconDir + "utilities-terminal.svg"
        if (/dolphin|nautilus|files/.test(id)) return iconDir + "system-file-manager.svg"
        if (/firefox|chrom|brave/.test(id)) return iconDir + "web-browser.svg"
        if (/settings|systemsettings/.test(id)) return iconDir + "preferences-system.svg"
        if (/tasks|monitor|btop/.test(id)) return iconDir + "utilities-system-monitor.svg"
        const e = DesktopEntries.heuristicLookup(w.appId)
        return "image://icon/" + ((e && e.icon) ? e.icon : (w.appId || "application-x-executable"))
    }

    PanelWindow {
        visible: root.shown
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qz-switcher"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: row.implicitWidth + 36
            height: 190
            radius: 22
            color: "#e0170d2a"
            border.width: 1
            border.color: "#579d6bff"

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 10
                Repeater {
                    model: root.wins
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool sel: index === root.current
                        width: 176; height: 152; radius: 16
                        color: sel ? "#26ffffff" : "#0fffffff"
                        border.width: sel ? 2 : 0
                        border.color: "#9d6bff"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Rectangle {
                            x: 12; y: 12; width: parent.width - 24; height: 96; radius: 10
                            color: "#0d0818"
                            Image {
                                anchors.centerIn: parent
                                width: 52; height: 52
                                sourceSize.width: 128; sourceSize.height: 128
                                smooth: true
                                source: root.iconFor(modelData)
                            }
                        }
                        Text {
                            x: 12; y: 118; width: parent.width - 24
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData.title || modelData.appId
                            elide: Text.ElideRight
                            color: "#e8e9ec"
                            font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
