// Quorzant Linux - Centro de control (Wi-Fi y Bluetooth) en Quickshell, sobre los servicios del sistema
// (NetworkManager y BlueZ a traves de /usr/libexec/quorzant-net). Sin datos de ejemplo.
// Se abre con:  quickshell -p /usr/share/quorzant/shell/shell.qml ipc call control toggle
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    property bool opened: false
    property int tab: 0                // 0 Wi-Fi, 1 Bluetooth
    property string wifiState: "unavailable"
    property string btState: "unavailable"
    property var networks: []
    property var devices: []
    property string selected: ""       // SSID que pide clave
    property string pendingPass: ""
    property bool showPass: false
    property string notice: ""

    readonly property string net: "/usr/libexec/quorzant-net"

    function toggle() { opened = !opened }

    IpcHandler {
        target: "control"
        function toggle(): void { root.opened = !root.opened }
    }

    onOpenedChanged: if (opened) { selected = ""; notice = ""; refresh() }

    function refresh() {
        wifiStateProc.running = true
        btStateProc.running = true
        if (wifiState !== "disabled") wifiListProc.running = true
        btListProc.running = true
    }

    Timer { interval: 6000; repeat: true; running: root.opened; onTriggered: root.refresh() }

    function act(args) {
        Quickshell.execDetached([root.net].concat(args))
        refreshLater.restart()
    }
    Timer { id: refreshLater; interval: 1500; onTriggered: root.refresh() }

    function signalText(s) { return s >= 75 ? "Señal excelente" : s >= 50 ? "Señal buena" : s >= 30 ? "Señal media" : "Señal débil" }

    Process {
        id: wifiStateProc
        command: [root.net, "wifi-state"]
        stdout: StdioCollector { onStreamFinished: root.wifiState = text.trim() }
    }
    Process {
        id: btStateProc
        command: [root.net, "bt-state"]
        stdout: StdioCollector { onStreamFinished: root.btState = text.trim() }
    }
    Process {
        id: wifiListProc
        command: [root.net, "wifi-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.networks = text.trim().split("\n").filter(l => l !== "").map(l => {
                    const p = l.split("|")
                    return { use: p[0] === "1", ssid: p[1], sig: parseInt(p[2]) || 0, sec: p[3] || "--", known: p[4] === "1" }
                })
            }
        }
    }
    Process {
        id: btListProc
        command: [root.net, "bt-list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.devices = text.trim().split("\n").filter(l => l !== "").map(l => {
                    const p = l.split("|")
                    return { conn: p[0] === "1", mac: p[1], name: p.slice(2).join("|") }
                })
            }
        }
    }
    // Conexion con clave: la clave entra por stdin (no queda en la lista de procesos)
    Process {
        id: connectProc
        stdinEnabled: true
        command: [root.net, "wifi-connect", root.selected]
        onStarted: write(root.pendingPass + "\n")
        onExited: { root.pendingPass = ""; root.selected = ""; refreshLater.restart() }
    }

    PanelWindow {
        id: win
        visible: root.opened
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "qz-control"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: root.opened = false }
        MouseArea { anchors.fill: parent; onClicked: root.opened = false }

        Rectangle {
            id: card
            width: 372
            height: body.implicitHeight + 28
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.top: parent.top
            anchors.topMargin: 54
            radius: 20
            color: "#e0170d2a"
            border.width: 1
            border.color: "#579d6bff"
            opacity: root.opened ? 1 : 0
            y: root.opened ? 54 : 44
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea { anchors.fill: parent }

            Column {
                id: body
                x: 14; y: 14
                width: parent.width - 28
                spacing: 12

                // ---------- pestanas ----------
                Rectangle {
                    width: parent.width; height: 46; radius: 12
                    color: "#0fffffff"
                    Row {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4
                        Repeater {
                            model: [ { g: "", t: "Wi-Fi" }, { g: "", t: "Bluetooth" } ]
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: (parent.width - 4) / 2; height: parent.height; radius: 9
                                color: root.tab === index ? "#9d6bff" : (tm.containsMouse ? "#14ffffff" : "transparent")
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Row {
                                    anchors.centerIn: parent; spacing: 8
                                    Text { text: modelData.g; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: modelData.t; color: "#ffffff"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                                }
                                MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; onClicked: { root.tab = index; root.selected = "" } }
                            }
                        }
                    }
                }

                // ---------- cabecera: titulo + interruptor ----------
                Item {
                    width: parent.width; height: 28
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.tab === 0 ? "Redes disponibles" : "Dispositivos"
                        color: "#f2f3f5"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.DemiBold
                    }
                    Rectangle {
                        id: sw
                        readonly property string st: root.tab === 0 ? root.wifiState : root.btState
                        readonly property bool on: st === "enabled"
                        visible: st !== "unavailable"
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: 42; height: 24; radius: 12
                        color: on ? "#9d6bff" : "#26ffffff"
                        Behavior on color { ColorAnimation { duration: 160 } }
                        Rectangle {
                            width: 18; height: 18; radius: 9; color: "#ffffff"; y: 3
                            x: sw.on ? 21 : 3
                            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                        }
                        MouseArea { anchors.fill: parent; onClicked: root.act([root.tab === 0 ? "wifi-toggle" : "bt-toggle"]) }
                    }
                }

                // ---------- mensajes de estado ----------
                Text {
                    visible: (root.tab === 0 && root.wifiState === "unavailable") || (root.tab === 1 && root.btState === "unavailable")
                    width: parent.width; wrapMode: Text.WordWrap
                    text: root.tab === 0 ? "Wi-Fi no disponible en este equipo." : "Bluetooth no disponible en este equipo."
                    color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }
                Text {
                    visible: root.tab === 0 && root.wifiState === "disabled"
                    width: parent.width; text: "Wi-Fi apagado."
                    color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }
                Text {
                    visible: root.tab === 1 && root.btState === "disabled"
                    width: parent.width; text: "Bluetooth apagado."
                    color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }
                Text {
                    visible: root.tab === 0 && root.wifiState === "enabled" && root.networks.length === 0
                    width: parent.width; text: "Buscando redes…"
                    color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }
                Text {
                    visible: root.tab === 1 && root.btState === "enabled" && root.devices.length === 0
                    width: parent.width; wrapMode: Text.WordWrap
                    text: "No hay dispositivos vinculados."
                    color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12
                }

                // ---------- lista Wi-Fi ----------
                Column {
                    visible: root.tab === 0 && root.wifiState === "enabled"
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.networks.slice(0, 7)
                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            readonly property bool asking: root.selected === modelData.ssid
                            readonly property bool secured: modelData.sec !== "--" && modelData.sec !== ""
                            width: parent.width
                            height: asking ? 118 : 56
                            radius: 14
                            color: rowm.containsMouse || asking ? "#1fffffff" : "#0fffffff"
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            clip: true

                            Rectangle {
                                x: 12; y: 12; width: 32; height: 32; radius: 16
                                color: modelData.use ? "#9d6bff" : "#14ffffff"
                                Text { anchors.centerIn: parent; text: ""; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 16 }
                            }
                            Column {
                                x: 56; y: 10
                                Text { text: modelData.ssid; color: "#f2f3f5"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.Medium }
                                Text {
                                    text: modelData.use ? "Conectado · " + root.signalText(modelData.sig)
                                                        : (row.secured ? root.signalText(modelData.sig) : "Red abierta, sin cifrado")
                                    color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 11
                                }
                            }
                            Text {
                                visible: row.secured
                                anchors.right: parent.right; anchors.rightMargin: 14; y: 20
                                text: ""; color: "#a99bc4"; font.family: "lucide"; font.pixelSize: 13
                            }
                            MouseArea {
                                id: rowm
                                x: 0; y: 0; width: parent.width; height: 56
                                hoverEnabled: true
                                onClicked: {
                                    if (modelData.use) root.act(["wifi-disconnect"])
                                    else if (row.secured && !modelData.known) { root.selected = modelData.ssid; root.pendingPass = ""; passInput.text = ""; passInput.forceActiveFocus() }
                                    else root.act(["wifi-connect", modelData.ssid])
                                }
                            }

                            // campo de clave
                            Rectangle {
                                visible: row.asking
                                x: 8; y: 62; width: parent.width - 16; height: 44; radius: 12
                                color: "#14ffffff"
                                border.width: 1; border.color: "#9d6bff"
                                TextInput {
                                    id: passInput
                                    anchors.left: parent.left; anchors.leftMargin: 14
                                    anchors.right: eye.left; anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    echoMode: root.showPass ? TextInput.Normal : TextInput.Password
                                    color: "#f2f3f5"; selectionColor: "#9d6bff"
                                    font.family: "Plus Jakarta Sans"; font.pixelSize: 13
                                    clip: true
                                    onAccepted: if (text !== "") { root.pendingPass = text; connectProc.running = true; text = "" }
                                    Keys.onEscapePressed: root.selected = ""
                                    Text {
                                        visible: passInput.text === ""
                                        text: "Clave de la red"; color: "#8a82a0"; font: passInput.font
                                    }
                                }
                                Text {
                                    id: eye
                                    anchors.right: go.left; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                                    text: root.showPass ? "" : ""; color: "#c2a3ff"; font.family: "lucide"; font.pixelSize: 15
                                    MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: root.showPass = !root.showPass }
                                }
                                Rectangle {
                                    id: go
                                    anchors.right: parent.right; anchors.rightMargin: 5; anchors.verticalCenter: parent.verticalCenter
                                    width: 82; height: 32; radius: 9; color: "#9d6bff"
                                    Text { anchors.centerIn: parent; text: "Conectar"; color: "#ffffff"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: if (passInput.text !== "") { root.pendingPass = passInput.text; connectProc.running = true; passInput.text = "" }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- lista Bluetooth ----------
                Column {
                    visible: root.tab === 1 && root.btState === "enabled"
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: root.devices.slice(0, 7)
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width; height: 56; radius: 14
                            color: bm.containsMouse ? "#1fffffff" : "#0fffffff"
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Rectangle {
                                x: 12; y: 12; width: 32; height: 32; radius: 16
                                color: modelData.conn ? "#9d6bff" : "#14ffffff"
                                Text { anchors.centerIn: parent; text: ""; color: "#ffffff"; font.family: "lucide"; font.pixelSize: 16 }
                            }
                            Column {
                                x: 56; y: 10
                                Text { text: modelData.name; color: "#f2f3f5"; font.family: "Plus Jakarta Sans"; font.pixelSize: 13; font.weight: Font.Medium }
                                Text { text: modelData.conn ? "Conectado" : "Vinculado"; color: "#a99bc4"; font.family: "Plus Jakarta Sans"; font.pixelSize: 11 }
                            }
                            MouseArea {
                                id: bm
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.act([modelData.conn ? "bt-disconnect" : "bt-connect", modelData.mac])
                            }
                        }
                    }
                    Rectangle {
                        width: parent.width; height: 40; radius: 12
                        color: sm.containsMouse ? "#1fffffff" : "#0fffffff"
                        Text { anchors.centerIn: parent; text: "Buscar dispositivos"; color: "#e8e9ec"; font.family: "Plus Jakarta Sans"; font.pixelSize: 12 }
                        MouseArea { id: sm; anchors.fill: parent; hoverEnabled: true; onClicked: root.act(["bt-scan"]) }
                    }
                }
            }
        }
    }
}
