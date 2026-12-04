// Quorzant Linux - interfaz en Quickshell: UN solo proceso con dock, isla dinamica y menu de inicio.
//   quickshell -p /usr/share/quorzant/shell/shell.qml
import Quickshell

ShellRoot {
    Dock { onStartMenuRequested: menu.toggle() }
    Island {}
    StartMenu { id: menu }
}
