// Quorzant Linux - Administrador de tareas (Quickshell).
// Pestanas: Procesos (con "Terminar") y Rendimiento (graficos de CPU, RAM y red).
//   quickshell -n -p /usr/share/quorzant/taskmanager/shell.qml     (Ctrl+Shift+Esc)
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    property int tab: 0
    property string query: ""
    property var cpuHist: []
    property var memHist: []
    property var rxHist: []
    property var txHist: []
    property real cpu: 0
    property real mem: 0
    property real memMB: 0
    property real disk: 0
    property real rx: 0
    property real tx: 0

    function push(arr, v) {
        const a = arr.slice(-59)
        a.push(v)
        return a
    }

    ListModel { id: procModel }

    // ---- datos ----
    Process {
        id: procs
        command: ["/usr/libexec/quorzant-procs"]
        stdout: StdioCollector {
            onStreamFinished: {
                const q = root.query.toLowerCase()
                const rows = []
                text.split("\n").forEach(line => {
                    const m = line.trim().match(/^(\d+)\s+([\d.]+)\s+(\d+)\s+(.*)$/)
                    if (m && (q === "" || m[4].toLowerCase().indexOf(q) >= 0))
                        rows.push({ pid: parseInt(m[1]), cpu: parseFloat(m[2]), memMB: Math.round(parseInt(m[3]) / 1024), name: m[4] })
                })
                for (let i = 0; i < rows.length; i++) {
                    if (i < procModel.count) procModel.set(i, rows[i])
                    else procModel.append(rows[i])
                }
                while (procModel.count > rows.length) procModel.remove(procModel.count - 1)
            }
        }
    }
    Process {
        id: sampler
        command: ["/usr/libexec/quorzant-sysstat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/).map(Number)
                if (p.length >= 6) {
                    root.cpu = p[0]; root.mem = p[1]; root.memMB = p[2]
                    root.disk = p[3]; root.rx = p[4]; root.tx = p[5]
                    root.cpuHist = root.push(root.cpuHist, p[0])
                    root.memHist = root.push(root.memHist, p[1])
                    root.rxHist = root.push(root.rxHist, p[4])
                    root.txHist = root.push(root.txHist, p[5])
                }
            }
        }
    }
    Timer {
        interval: 1500; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            if (!sampler.running) sampler.running = true
            if (root.tab === 0 && !procs.running) procs.running = true
        }
    }

    // ---- componentes ----
    component Tab: Rectangle {
        property string label: ""
        property int index: 0
        height: 34; width: tl.implicitWidth + 32; radius: 10
        color: root.tab === index ? "#338b5cf6" : (m.containsMouse ? "#1f8b5cf6" : "transparent")
        Text { id: tl; anchors.centerIn: parent; text: parent.label
               color: root.tab === parent.index ? "#ffffff" : "#9ca3af"
               font.family: "JetBrains Mono"; font.pixelSize: 13 }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: root.tab = parent.index }
    }

    component Graph: Item {
        property var values: []
        property real maxValue: 100
        property string title: ""
        property string unit: ""
        property color line: "#a78bfa"
        onValuesChanged: cv.requestPaint()
        Rectangle { anchors.fill: parent; radius: 14; color: "#13111c"; border.width: 1; border.color: "#33a78bfa" }
        Text { x: 14; y: 10; text: parent.title; color: "#f3f4f6"; font.family: "JetBrains Mono"; font.pixelSize: 13; font.bold: true }
        Text { anchors.right: parent.right; anchors.rightMargin: 14; y: 10
               text: parent.values.length ? parent.values[parent.values.length - 1] + parent.unit : ""
               color: "#c4b5fd"; font.family: "JetBrains Mono"; font.pixelSize: 13 }
        Canvas {
            id: cv
            anchors.fill: parent
            anchors.topMargin: 36; anchors.margins: 12
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const v = parent.values
                if (v.length < 2) return
                let mx = parent.maxValue
                if (mx <= 0) { mx = 1; for (let i = 0; i < v.length; i++) mx = Math.max(mx, v[i]) }
                const w = width, h = height, n = v.length
                ctx.beginPath()
                ctx.moveTo(0, h)
                for (let i = 0; i < n; i++) ctx.lineTo(i * w / 59, h - Math.min(1, v[i] / mx) * (h - 4))
                ctx.lineTo((n - 1) * w / 59, h)
                ctx.closePath()
                ctx.fillStyle = "rgba(139,92,246,0.25)"
                ctx.fill()
                ctx.beginPath()
                for (let i = 0; i < n; i++) {
                    const x = i * w / 59, y = h - Math.min(1, v[i] / mx) * (h - 4)
                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                }
                ctx.strokeStyle = "#a78bfa"
                ctx.lineWidth = 2
                ctx.stroke()
            }
        }
    }

    FloatingWindow {
        id: win
        title: "Administrador de tareas"
        implicitWidth: 860
        implicitHeight: 600
        color: "#0b0a12"

        Column {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            Row {
                spacing: 6
                Tab { label: "Procesos"; index: 0 }
                Tab { label: "Rendimiento"; index: 1 }
            }

            // ---- Procesos ----
            Item {
                visible: root.tab === 0
                width: parent.width
                height: parent.height - 54

                Rectangle {
                    id: search
                    width: parent.width; height: 36; radius: 12
                    color: "#13111c"; border.width: 1; border.color: "#33a78bfa"
                    TextInput {
                        anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f3f4f6"
                        font.family: "JetBrains Mono"; font.pixelSize: 13
                        onTextChanged: root.query = text
                        Text {
                            visible: parent.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Buscar proceso..."
                            color: "#6b7280"; font: parent.font
                        }
                    }
                }

                Row {
                    id: head
                    y: 48; height: 24
                    spacing: 0
                    Text { width: 360; text: "Nombre"; color: "#9ca3af"; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    Text { width: 90;  text: "PID";    color: "#9ca3af"; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    Text { width: 90;  text: "CPU";    color: "#9ca3af"; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    Text { width: 120; text: "Memoria"; color: "#9ca3af"; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                }

                ListView {
                    y: 76
                    width: parent.width
                    height: parent.height - 76
                    clip: true
                    model: procModel
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Rectangle {
                        required property int pid
                        required property real cpu
                        required property int memMB
                        required property string name
                        width: ListView.view.width
                        height: 32; radius: 8
                        color: rowm.containsMouse ? "#228b5cf6" : "transparent"
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            leftPadding: 2
                            Text { width: 360; text: name; elide: Text.ElideRight; color: "#f3f4f6"; font.family: "JetBrains Mono"; font.pixelSize: 13 }
                            Text { width: 90;  text: pid;  color: "#9ca3af"; font.family: "JetBrains Mono"; font.pixelSize: 13 }
                            Text { width: 90;  text: cpu.toFixed(1) + "%"; color: cpu > 50 ? "#f9a8d4" : "#f3f4f6"; font.family: "JetBrains Mono"; font.pixelSize: 13 }
                            Text { width: 120; text: memMB + " MB"; color: "#f3f4f6"; font.family: "JetBrains Mono"; font.pixelSize: 13 }
                        }
                        MouseArea { id: rowm; anchors.fill: parent; hoverEnabled: true }
                        Rectangle {
                            anchors.right: parent.right; anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            visible: rowm.containsMouse || endm.containsMouse
                            width: 92; height: 24; radius: 8
                            color: endm.containsMouse ? "#ef4444" : "#5b2a4a"
                            Text { anchors.centerIn: parent; text: "Terminar"; color: "#ffffff"; font.family: "JetBrains Mono"; font.pixelSize: 11 }
                            MouseArea {
                                id: endm; anchors.fill: parent; hoverEnabled: true
                                onClicked: Quickshell.execDetached(["kill", String(pid)])
                            }
                        }
                    }
                }
            }

            // ---- Rendimiento ----
            Item {
                visible: root.tab === 1
                width: parent.width
                height: parent.height - 54
                Graph { x: 0; y: 0; width: parent.width / 2 - 7; height: 200
                        title: "CPU"; unit: "%"; values: root.cpuHist; maxValue: 100 }
                Graph { x: parent.width / 2 + 7; y: 0; width: parent.width / 2 - 7; height: 200
                        title: "Memoria"; unit: "%"; values: root.memHist; maxValue: 100 }
                Graph { x: 0; y: 214; width: parent.width / 2 - 7; height: 200
                        title: "Descarga"; unit: " KB/s"; values: root.rxHist; maxValue: 0 }
                Graph { x: parent.width / 2 + 7; y: 214; width: parent.width / 2 - 7; height: 200
                        title: "Subida"; unit: " KB/s"; values: root.txHist; maxValue: 0 }
                Text {
                    y: 430
                    text: "Memoria en uso: " + (root.memMB / 1024).toFixed(1) + " GB     Disco (/var): " + Math.round(root.disk) + "%"
                    color: "#9ca3af"; font.family: "JetBrains Mono"; font.pixelSize: 13
                }
            }
        }
    }
}
