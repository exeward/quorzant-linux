// Quorzant Linux - Configuracion (Quickshell).
// Barra lateral con secciones; cada opcion llama a herramientas que ya existen
// (hyprctl, wpctl, nmcli, tuned-adm, bootc). Lo avanzado se abre en Ajustes de KDE.
//   quickshell -n -p /usr/share/quorzant/settings/shell.qml     (Super+I)
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    property int page: 0
    property string kernel: "..."
    property string host: "..."
    property string wifi: "Sin datos"
    property real volume: 0.5

    readonly property var sections: [
        "Sistema", "Pantalla", "Sonido", "Red e Internet", "Bluetooth",
        "Energia", "Aplicaciones", "Mas ajustes"
    ]

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    Process {
        id: info
        command: ["sh", "-c", "echo $(uname -r); echo $(hostname); nmcli -t -f active,ssid dev wifi 2>/dev/null | grep '^yes' | head -1 | cut -d: -f2"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                root.kernel = l[0] || "?"
                root.host = l[1] || "?"
                root.wifi = l[2] ? l[2] : "Sin Wi-Fi conectado"
            }
        }
    }

    component Title: Text {
        color: "#ffffff"; font.family: "JetBrains Mono"; font.pixelSize: 22; font.bold: true
    }
    component Body: Text {
        color: "#cfc6ec"; font.family: "JetBrains Mono"; font.pixelSize: 13; wrapMode: Text.WordWrap
    }
    component Btn: Rectangle {
        id: b
        property string label: ""
        property bool primary: false
        signal clicked()
        height: 38; width: bl.implicitWidth + 34; radius: 12
        color: m.pressed ? "#6d28d9" : (primary ? (m.containsMouse ? "#8b5cf6" : "#7c3aed")
                                                : (m.containsMouse ? "#2f2254" : "#221a40"))
        border.width: 1; border.color: primary ? "#a78bfa" : "#44a78bfa"
        Behavior on color { ColorAnimation { duration: 120 } }
        Text { id: bl; anchors.centerIn: parent; text: b.label; color: "#ffffff"
               font.family: "JetBrains Mono"; font.pixelSize: 13 }
        MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; onClicked: b.clicked() }
    }
    component Card: Rectangle {
        radius: 16; color: "#140c26"; border.width: 1; border.color: "#33a78bfa"
    }

    FloatingWindow {
        id: win
        title: "Configuracion"
        implicitWidth: 940
        implicitHeight: 620
        color: "#0e081a"

        // ---- barra lateral ----
        Rectangle {
            id: side
            width: 230; height: parent.height
            color: "#0b0615"
            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 4
                Text {
                    text: "Configuracion"
                    color: "#ffffff"; font.family: "JetBrains Mono"; font.pixelSize: 17; font.bold: true
                    bottomPadding: 14; leftPadding: 6
                }
                Repeater {
                    model: root.sections
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: side.width - 28; height: 40; radius: 12
                        color: root.page === index ? "#4c2fa0" : (hm.containsMouse ? "#22183f" : "transparent")
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: 14; text: modelData
                            color: root.page === parent.index ? "#ffffff" : "#b3a8d8"
                            font.family: "JetBrains Mono"; font.pixelSize: 13
                        }
                        MouseArea { id: hm; anchors.fill: parent; hoverEnabled: true; onClicked: root.page = index }
                    }
                }
            }
        }

        // ---- contenido ----
        Item {
            x: side.width; width: parent.width - side.width; height: parent.height

            // 0 Sistema
            Column {
                visible: root.page === 0
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Quorzant Linux" }
                Body { text: "Rendimiento. Privacidad. Libertad." }
                Card {
                    width: parent.width; height: 120
                    Column {
                        anchors.fill: parent; anchors.margins: 20; spacing: 8
                        Body { text: "Equipo:  " + root.host }
                        Body { text: "Kernel:  " + root.kernel }
                        Body { text: "Base:    Fedora Atomic (actualizaciones atomicas con bootc)" }
                    }
                }
                Row {
                    spacing: 12
                    Btn { label: "Buscar actualizaciones"; primary: true
                          onClicked: root.run("foot -e sh -c 'sudo bootc upgrade; echo; read -p \"Enter para cerrar\" x'") }
                    Btn { label: "Ver version en terminal"
                          onClicked: root.run("foot -e sh -c 'fastfetch; read x'") }
                }
            }

            // 1 Pantalla
            Column {
                visible: root.page === 1
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Pantalla" }
                Body { text: "Escala de la interfaz. Se aplica ahora y queda guardada para los proximos inicios." }
                Row {
                    spacing: 12
                    Repeater {
                        model: [ { t: "100%", s: "1" }, { t: "125%", s: "1.25" }, { t: "150%", s: "1.5" }, { t: "200%", s: "2" } ]
                        delegate: Btn {
                            required property var modelData
                            label: modelData.t
                            onClicked: root.run("hyprctl keyword monitor ',preferred,auto," + modelData.s + "'; " +
                                "mkdir -p \"$HOME/.config/quorzant\"; " +
                                "printf 'hl.monitor({ output = \"\", mode = \"preferred\", position = \"auto\", scale = " + modelData.s + " })\\n' > \"$HOME/.config/quorzant/user.lua\"")
                        }
                    }
                }
                Body { text: "Para resolucion, varios monitores y rotacion se usan los ajustes avanzados." }
                Btn { label: "Ajustes avanzados de pantalla"; onClicked: root.run("systemsettings kcm_kscreen") }
            }

            // 2 Sonido
            Column {
                visible: root.page === 2
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Sonido" }
                Body { text: "Volumen general" }
                Row {
                    spacing: 12
                    Btn { label: "- 10%"; onClicked: root.run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 10%-") }
                    Btn { label: "+ 10%"; onClicked: root.run("wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 10%+") }
                    Btn { label: "Silenciar / activar"; onClicked: root.run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") }
                }
                Btn { label: "Abrir mezclador (aplicaciones y dispositivos)"; primary: true; onClicked: root.run("pavucontrol") }
            }

            // 3 Red
            Column {
                visible: root.page === 3
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Red e Internet" }
                Card {
                    width: parent.width; height: 70
                    Body { anchors.verticalCenter: parent.verticalCenter; x: 20; text: "Wi-Fi:  " + root.wifi }
                }
                Row {
                    spacing: 12
                    Btn { label: "Wi-Fi activado"; onClicked: root.run("nmcli radio wifi on") }
                    Btn { label: "Wi-Fi apagado"; onClicked: root.run("nmcli radio wifi off") }
                    Btn { label: "Modo avion"; onClicked: root.run("nmcli radio all off") }
                }
                Btn { label: "Editar conexiones"; primary: true; onClicked: root.run("nm-connection-editor") }
            }

            // 4 Bluetooth
            Column {
                visible: root.page === 4
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Bluetooth" }
                Row {
                    spacing: 12
                    Btn { label: "Activar"; onClicked: root.run("bluetoothctl power on") }
                    Btn { label: "Apagar"; onClicked: root.run("bluetoothctl power off") }
                }
                Btn { label: "Administrar dispositivos"; primary: true; onClicked: root.run("blueman-manager") }
            }

            // 5 Energia
            Column {
                visible: root.page === 5
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Energia" }
                Body { text: "Perfil de rendimiento del equipo." }
                Row {
                    spacing: 12
                    Btn { label: "Ahorro"; onClicked: root.run("tuned-adm profile powersave") }
                    Btn { label: "Equilibrado"; onClicked: root.run("tuned-adm profile balanced") }
                    Btn { label: "Rendimiento"; primary: true; onClicked: root.run("tuned-adm profile throughput-performance") }
                }
                Body { text: "Bloqueo automatico: a los 5 minutos de inactividad." }
            }

            // 6 Aplicaciones
            Column {
                visible: root.page === 6
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Aplicaciones" }
                Body { text: "Instalar, actualizar y quitar programas (Flatpak y paquetes del sistema)." }
                Btn { label: "Abrir tienda de aplicaciones"; primary: true; onClicked: root.run("plasma-discover") }
                Btn { label: "Administrador de tareas"; onClicked: root.run("env QT_QUICK_BACKEND=software quickshell -n -p /usr/share/quorzant/taskmanager/shell.qml") }
            }

            // 7 Mas ajustes
            Column {
                visible: root.page === 7
                anchors.fill: parent; anchors.margins: 32; spacing: 18
                Title { text: "Mas ajustes" }
                Body { text: "Teclado, idioma, usuarios, impresoras, privacidad y mas, en los ajustes completos del sistema." }
                Btn { label: "Abrir ajustes completos"; primary: true; onClicked: root.run("systemsettings") }
                Btn { label: "Atajos de teclado (lista)"; onClicked: root.run("sh -c 'wofi --dmenu -i -p Atajos -c /usr/share/quorzant/wofi/config -s /usr/share/quorzant/wofi/style.css < /usr/share/quorzant/atajos.txt'") }
            }
        }
    }
}
