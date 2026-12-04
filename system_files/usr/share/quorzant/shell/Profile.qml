// Quorzant Linux - perfil del usuario, leido de ~/.config/quorzant/profile.json
// (lo edita Configuracion > Cuentas). Se recarga solo cuando el archivo cambia.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    property string displayName: Quickshell.env("USER") || "quorzant"
    property string status: "En línea"
    property string badge: "Zero Telemetry"
    property string avatar: ""
    property string banner: ""
    property string nameColor: "#f3f4f6"

    function apply(raw) {
        try {
            const d = JSON.parse(raw)
            if (d.displayName) displayName = d.displayName
            if (d.status !== undefined) status = d.status
            if (d.badges && d.badges.length > 0) badge = d.badges[0]
            avatar = d.avatar || ""
            banner = d.banner || ""
            nameColor = d.nameColor || "#f3f4f6"
        } catch (e) {
            // archivo a medio escribir o invalido: se conservan los valores anteriores
        }
    }

    FileView {
        path: Quickshell.env("HOME") + "/.config/quorzant/profile.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.apply(text())
    }
}
