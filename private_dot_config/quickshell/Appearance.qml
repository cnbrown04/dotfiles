pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Desktop dark/light mode, backed by ~/.local/bin/appearance (~/config.md 1.35). GSettings owns the state;
// `gsettings monitor` keeps this in sync when something else changes it.
Singleton {
    id: ap

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/appearance"
    property bool dark: true

    function toggle() {
        dark = !dark;
        Quickshell.execDetached([bin, dark ? "dark" : "light"]);
    }

    function refresh() { if (!poll.running) poll.running = true; }

    Process {
        id: poll
        command: [ap.bin, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { ap.dark = JSON.parse(text).dark; } catch (e) {}
            }
        }
    }

    // One line per change of the color-scheme key
    Process {
        running: true
        command: ["gsettings", "monitor", "org.gnome.desktop.interface", "color-scheme"]
        stdout: SplitParser { onRead: ap.refresh() }
    }

    Component.onCompleted: refresh()
}
