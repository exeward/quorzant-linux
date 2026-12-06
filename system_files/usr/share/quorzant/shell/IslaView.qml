// Vista pura (solo QtQuick): estados min / hover / big / msg y burbuja de actividad
import QtQuick

Item {
    id: root
    width: 760; height: 280
    property string mode: "min"          // min | big | msg
    property bool playing: false
    property string title: ""
    property string artist: ""
    property string art: ""
    property real position: 0
    property real length: 0
    property string msgTitle: ""
    property string msgText: ""
    property real activity: -1           // 0..1; -1 oculta la burbuja
    property string activityText: ""
    property int page: 0
    // datos y acciones que entrega el envoltorio (Island.qml)
    property int vol: 0
    property int bri: 0
    property bool wifiOn: false
    property bool btOn: false
    property bool dnd: false
    property int cpu: 0
    property int mem: 0
    property bool mic: false
    property bool cam: false
    property bool shield: false
    property int timerLeft: -1
    property int timerSel: 5
    property var notes: []
    signal setVol(int v); signal setBri(int v)
    signal toggleWifi(); signal toggleBt(); signal toggleDnd()
    signal startTimer(int minutes); signal stopTimer(); signal clearNotes()
    property date now: new Date()
    property string iconDir: "../iconos/"
    property alias island: isl
    property alias bubble: bub
    signal playPause(); signal next(); signal previous()

    readonly property color accent: "#9d6bff"
    readonly property bool hovered: hh.hovered && mode === "min"
    readonly property bool hasMedia: title !== ""
    readonly property string ui: "Plus Jakarta Sans"
    readonly property string mono: "JetBrains Mono"
    function clock(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
    function notify(t, d) { msgTitle = t; msgText = d; mode = "msg"; back.restart() }
    Timer { id: back; interval: 2100; onTriggered: if (root.mode === "msg") root.mode = "min" }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    component Anim: NumberAnimation { duration: 500; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.34, 1.35, 0.5, 1, 1, 1] }
    component Eq: Row {
        spacing: 2.5; height: 14
        Repeater {
            model: 4
            Rectangle {
                id: b
                required property int index
                width: 2.5; radius: 2; height: [5, 10, 7, 12][index]; anchors.verticalCenter: parent.verticalCenter
                gradient: Gradient { GradientStop { position: 0; color: "#ff9be0" } GradientStop { position: 1; color: root.accent } }
                SequentialAnimation on height {
                    running: root.playing; loops: Animation.Infinite
                    onRunningChanged: if (!running) b.height = [5, 10, 7, 12][b.index]
                    PauseAnimation { duration: [0, 200, 400, 100][b.index] }
                    NumberAnimation { to: 14; duration: 350; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 4; duration: 350; easing.type: Easing.InOutSine }
                }
            }
        }
    }
    component Btn: Rectangle {
        id: btn
        property string icon
        property int size: 36
        property bool solid: false
        signal clicked()
        width: size; height: size; radius: size / 2
        color: solid ? "white" : (h.hovered ? "#33ffffff" : "transparent")
        Image { anchors.centerIn: parent; source: root.iconDir + btn.icon + ".svg"; sourceSize: Qt.size(40, 40); width: 19; height: 19 }
        HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: btn.clicked() }
    }

    Rectangle {
        id: isl
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.mode === "big" ? 0 : 3
        width: root.mode === "big" ? 470 : root.mode === "msg" ? 390 : root.hovered ? 420 : 310
        height: root.mode === "big" ? 262 : root.mode === "msg" ? 54 : 32
        radius: root.mode === "big" ? 38 : root.mode === "msg" ? 27 : 16
        color: "black"; border.width: 1; border.color: root.hovered ? "#1fffffff" : "#14ffffff"
        clip: true
        Behavior on width { Anim {} }
        Behavior on height { Anim {} }
        Behavior on radius { Anim { duration: 400 } }
        Behavior on y { Anim { duration: 400 } }
        HoverHandler { id: hh }
        TapHandler { onTapped: root.mode = root.mode === "big" ? "min" : "big" }

        // reposo y hover
        Item {
            anchors.fill: parent; opacity: root.mode === "min" ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 250 } }
            Image {
                id: disc; x: 5; anchors.verticalCenter: parent.verticalCenter; width: 23; height: 23
                source: root.iconDir + "pulsar-core.svg"; sourceSize: Qt.size(46, 46); smooth: true; mipmap: true
                RotationAnimator on rotation { from: 0; to: 360; duration: 7000; loops: Animation.Infinite; running: true; paused: !root.playing }
            }
            Text {
                x: 38; anchors.verticalCenter: parent.verticalCenter; width: root.hovered ? 130 : 0; clip: true
                text: root.hasMedia ? root.title : "Sin reproducción"; elide: Text.ElideRight
                color: "white"; font { family: root.ui; pixelSize: 12; weight: Font.DemiBold }
                opacity: root.hovered ? 1 : 0; Behavior on width { Anim { duration: 350 } } Behavior on opacity { NumberAnimation { duration: 250 } }
            }
            Row {
                spacing: 8; anchors.verticalCenter: parent.verticalCenter
                x: parent.width * (root.hovered ? 0.63 : 0.5) - width / 2
                Behavior on x { enabled: root.hovered; Anim { duration: 350 } }
                Text { id: hm; text: Qt.formatDateTime(root.now, "HH:mm"); color: "white"; font { family: root.ui; pixelSize: 13; weight: Font.ExtraBold } }
                Text { anchors.baseline: hm.baseline; text: ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"][root.now.getDay()] + " " + root.now.getDate(); color: "#9c8fbb"; font { family: root.ui; pixelSize: 11; weight: Font.DemiBold } }
            }
            Eq { anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter } }
        }

        // abierta
        Item {
            width: 470; height: 262; anchors.horizontalCenter: parent.horizontalCenter
            opacity: root.mode === "big" ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 250 } }
            Item {
                visible: root.page === 0; anchors.fill: parent
                Image { x: 24; y: 20; width: 66; height: 66; source: root.art !== "" ? root.art : root.iconDir + "portada.png"; fillMode: Image.PreserveAspectCrop; smooth: true; mipmap: true }
                Column {
                    x: 106; y: 36; width: 290; spacing: 3
                    Text { width: parent.width; elide: Text.ElideRight; text: root.hasMedia ? root.title : "Nada sonando"; color: "white"; font { family: root.ui; pixelSize: 14; weight: Font.Bold } }
                    Text { width: parent.width; elide: Text.ElideRight; text: root.artist; color: "#a99bc4"; font { family: root.ui; pixelSize: 12 } }
                }
                Eq { anchors.right: parent.right; anchors.rightMargin: 30; y: 46 }
                Text { x: 24; y: 99; text: root.clock(root.position); color: "#9c8fbb"; font { family: root.mono; pixelSize: 10 } }
                Rectangle {
                    x: 62; y: 104; width: 346; height: 5; radius: 3; color: "#33ffffff"
                    Rectangle { height: 5; radius: 3; color: root.accent; width: root.length > 0 ? parent.width * Math.min(1, root.position / root.length) : 0 }
                }
                Text { anchors.right: parent.right; anchors.rightMargin: 24; y: 99; text: root.clock(root.length); color: "#9c8fbb"; font { family: root.mono; pixelSize: 10 } }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 126; spacing: 20
                    Btn { icon: "skip-back"; anchors.verticalCenter: parent.verticalCenter; onClicked: root.previous() }
                    Btn { icon: root.playing ? "pause-oscuro" : "play-oscuro"; size: 40; solid: true; onClicked: root.playPause() }
                    Btn { icon: "skip-forward"; anchors.verticalCenter: parent.verticalCenter; onClicked: root.next() }
                }
            }
            // ---------- paginas 1-4 (datos reales que entrega el envoltorio) ----------
            // 1 Controles
            Item {
                visible: root.page === 1; anchors.fill: parent
                Row {
                    x: 24; y: 24; spacing: 10
                    Repeater {
                        model: [ { n: "Wi-Fi", i: "wifi", on: root.wifiOn, s: 0 }, { n: "Bluetooth", i: "bluetooth", on: root.btOn, s: 1 }, { n: "No molestar", i: "moon", on: root.dnd, s: 2 } ]
                        Rectangle {
                            id: chip
                            required property var modelData
                            width: 134; height: 44; radius: 14
                            color: modelData.on ? root.accent : "#14ffffff"
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Row { anchors.centerIn: parent; spacing: 8
                                Image { width: 16; height: 16; sourceSize: Qt.size(32, 32); source: root.iconDir + chip.modelData.i + ".svg"; anchors.verticalCenter: parent.verticalCenter }
                                Text { text: chip.modelData.n; color: "white"; font.family: root.ui; font.pixelSize: 12; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
                            TapHandler { onTapped: chip.modelData.s === 0 ? root.toggleWifi() : chip.modelData.s === 1 ? root.toggleBt() : root.toggleDnd() }
                        }
                    }
                }
                Repeater {
                    model: [ { g: "", k: 0, y: 100 }, { g: "", k: 1, y: 148 } ]
                    Item {
                        id: sl
                        required property var modelData
                        x: 24; y: modelData.y; width: 422; height: 30
                        readonly property int val: modelData.k === 0 ? root.vol : root.bri
                        Text { text: sl.modelData.g; color: "#e8e9ec"; font.family: "lucide"; font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle {
                            x: 34; width: parent.width - 96; height: 7; radius: 4; color: "#33ffffff"; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { width: parent.width * sl.val / 100; height: parent.height; radius: 4; color: root.accent }
                            MouseArea {
                                anchors.fill: parent; anchors.topMargin: -10; anchors.bottomMargin: -10
                                function put(mx) { const v = Math.max(0, Math.min(100, Math.round(100 * mx / width))); if (sl.modelData.k === 0) root.setVol(v); else root.setBri(Math.max(1, v)) }
                                onPressed: mouse => put(mouse.x)
                                onPositionChanged: mouse => put(mouse.x)
                            }
                        }
                        Text { anchors.right: parent.right; text: sl.val + "%"; color: "white"; font.family: root.mono; font.pixelSize: 11; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }
            // 2 Temporizador
            Item {
                visible: root.page === 2; anchors.fill: parent
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 22
                    text: root.timerLeft >= 0 ? root.clock(root.timerLeft) : root.clock(root.timerSel * 60)
                    color: root.timerLeft >= 0 ? "white" : "#a99bc4"; font { family: root.mono; pixelSize: 44; weight: Font.Bold }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 100; spacing: 8
                    Repeater {
                        model: [1, 5, 10, 25]
                        Rectangle {
                            id: pr
                            required property int modelData
                            width: 62; height: 32; radius: 16
                            color: root.timerSel === modelData && root.timerLeft < 0 ? root.accent : "#14ffffff"
                            Text { anchors.centerIn: parent; text: pr.modelData + " min"; color: "white"; font { family: root.ui; pixelSize: 12 } }
                            TapHandler { onTapped: if (root.timerLeft < 0) root.timerSel = pr.modelData }
                        }
                    }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter; y: 154; width: 150; height: 40; radius: 20
                    color: root.timerLeft >= 0 ? "#33ffffff" : "white"
                    Text { anchors.centerIn: parent; text: root.timerLeft >= 0 ? "Detener" : "Iniciar"; color: root.timerLeft >= 0 ? "white" : "black"; font { family: root.ui; pixelSize: 13; weight: Font.Bold } }
                    TapHandler { onTapped: root.timerLeft >= 0 ? root.stopTimer() : root.startTimer(root.timerSel) }
                }
            }
            // 3 Sistema
            Item {
                visible: root.page === 3; anchors.fill: parent
                Repeater {
                    model: [ { n: "CPU", k: 0, y: 28 }, { n: "RAM", k: 1, y: 70 } ]
                    Item {
                        id: pf
                        required property var modelData
                        x: 24; y: modelData.y; width: 422; height: 28
                        readonly property int val: modelData.k === 0 ? root.cpu : root.mem
                        Text { text: pf.modelData.n; width: 44; color: "#9c8fbb"; font.family: root.mono; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle {
                            x: 50; width: parent.width - 112; height: 7; radius: 4; color: "#33ffffff"; anchors.verticalCenter: parent.verticalCenter
                            Rectangle { width: parent.width * pf.val / 100; height: parent.height; radius: 4; color: pf.val > 85 ? "#ff6b6b" : root.accent; Behavior on width { NumberAnimation { duration: 400 } } }
                        }
                        Text { anchors.right: parent.right; text: pf.val + "%"; color: "white"; font.family: root.mono; font.pixelSize: 11; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                Row {
                    x: 24; y: 124; spacing: 8
                    Repeater {
                        model: [ { t: "Micrófono", on: root.mic }, { t: "Cámara", on: root.cam }, { t: "Escudo", on: root.shield } ]
                        Rectangle {
                            id: sc
                            required property var modelData
                            width: sct.implicitWidth + 26; height: 30; radius: 15
                            color: modelData.on ? "#339d6bff" : "#14ffffff"
                            Text { id: sct; anchors.centerIn: parent; text: sc.modelData.t + (sc.modelData.on ? " activo" : ""); color: sc.modelData.on ? "#c2a3ff" : "#9c8fbb"; font { family: root.ui; pixelSize: 11 } }
                        }
                    }
                }
            }
            // 4 Avisos
            Item {
                visible: root.page === 4; anchors.fill: parent
                Text { visible: root.notes.length === 0; anchors.centerIn: parent; text: "Sin avisos"; color: "#a99bc4"; font { family: root.ui; pixelSize: 14 } }
                Column {
                    x: 22; y: 18; width: 426; spacing: 6
                    Repeater {
                        model: root.notes.slice(0, 3)
                        Rectangle {
                            id: nt
                            required property var modelData
                            width: parent.width; height: 48; radius: 14; color: "#0fffffff"
                            Column { x: 14; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28
                                Text { width: parent.width; elide: Text.ElideRight; text: nt.modelData.title; color: "white"; font { family: root.ui; pixelSize: 12; weight: Font.Bold } }
                                Text { width: parent.width; elide: Text.ElideRight; text: nt.modelData.text; color: "#a99bc4"; font { family: root.ui; pixelSize: 10 } } }
                        }
                    }
                }
                Rectangle {
                    visible: root.notes.length > 0
                    anchors.right: parent.right; anchors.rightMargin: 22; y: 176; width: 76; height: 26; radius: 13; color: "#14ffffff"
                    Text { anchors.centerIn: parent; text: "Borrar"; color: "#e8e9ec"; font { family: root.ui; pixelSize: 11 } }
                    TapHandler { onTapped: root.clearNotes() }
                }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 11
                width: tabs.width + 6; height: 32; radius: 16; color: "#0fffffff"
                Row {
                    id: tabs; anchors.centerIn: parent; spacing: 4
                    Repeater {
                        model: ["music", "sliders-horizontal", "history", "gauge", "bell"]
                        Rectangle {
                            id: tab
                            required property int index
                            required property string modelData
                            readonly property bool on: root.page === index
                            width: on ? 52 : 38; height: 26; radius: 13; color: on ? root.accent : "transparent"
                            Behavior on width { Anim { duration: 300 } }
                            Image { anchors.centerIn: parent; width: 15; height: 15; sourceSize: Qt.size(30, 30); source: root.iconDir + tab.modelData + ".svg"; opacity: tab.on ? 1 : 0.5 }
                            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.page = tab.index }
                        }
                    }
                }
            }
            WheelHandler { onWheel: e => { if (!cool.running) { root.page = Math.max(0, Math.min(4, root.page + (e.angleDelta.y < 0 ? 1 : -1))); cool.start() } } }
            Timer { id: cool; interval: 350 }
        }

        // aviso
        Item {
            anchors.fill: parent; opacity: root.mode === "msg" ? 1 : 0; visible: opacity > 0; Behavior on opacity { NumberAnimation { duration: 250 } }
            Rectangle {
                x: 10; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: 17; color: root.accent
                Image { anchors.centerIn: parent; width: 17; height: 17; sourceSize: Qt.size(34, 34); source: root.iconDir + "bell.svg" }
            }
            Column {
                x: 58; anchors.verticalCenter: parent.verticalCenter
                Text { text: root.msgTitle; color: "white"; font { family: root.ui; pixelSize: 13; weight: Font.Bold } }
                Text { text: root.msgText; color: "#a99bc4"; font { family: root.ui; pixelSize: 11 } }
            }
        }
    }

    // burbuja de actividad
    Rectangle {
        id: bub
        readonly property bool shown: root.activity >= 0 && root.mode === "min"
        y: 3; height: 32; radius: 16; width: shown ? row.width + 16 : 0
        x: isl.x + isl.width + 8; color: "black"; border.width: 1; border.color: "#17ffffff"
        opacity: shown ? 1 : 0; scale: shown ? 1 : 0.5; Behavior on opacity { NumberAnimation { duration: 250 } } Behavior on scale { Anim { duration: 450 } }
        Row {
            id: row; x: 5; anchors.verticalCenter: parent.verticalCenter; spacing: 7
            Canvas {
                width: 22; height: 22
                property real v: root.activity
                onVChanged: requestPaint()
                onPaint: {
                    var c = getContext("2d"); c.reset(); c.lineWidth = 3.5
                    c.strokeStyle = "#38ffffff"; c.beginPath(); c.arc(11, 11, 9, 0, 2 * Math.PI); c.stroke()
                    c.strokeStyle = root.accent; c.beginPath(); c.arc(11, 11, 9, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.max(0, v)); c.stroke()
                }
            }
            Text { anchors.verticalCenter: parent.verticalCenter; text: root.activityText; color: "white"; font { family: root.mono; pixelSize: 11 } }
        }
    }
}
