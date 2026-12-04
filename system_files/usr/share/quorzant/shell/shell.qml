// Quorzant Linux - interfaz en Quickshell: UN solo proceso con dock, isla dinamica y menu de inicio.
//   quickshell -p /usr/share/quorzant/shell/shell.qml
import Quickshell

ShellRoot {
    Profile { id: prof }
    Dock { onStartMenuRequested: menu.toggle() }
    StartMenu { id: menu; profile: prof }
    ControlCenter { }
    Osd { }
    Switcher { }
    Island { }
}
