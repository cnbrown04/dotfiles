// Quickshell entry point: a bar on every monitor, the dock, the polkit agent and the keybinds cheat sheet.
// Notifications are Hokum (hokum.service), not Quickshell.
// Reloads automatically when any file in this directory is saved.
import Quickshell
import QtQuick

ShellRoot {
    Bar {}
    Dock {}
    PolkitDialog {}
    AirDropPicker {}
    Cheatsheet {}
}
