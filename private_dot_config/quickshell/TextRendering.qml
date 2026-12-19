pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Text rendering (font smoothing + FreeType stem darkening), backed by ~/.local/bin/text-rendering (~/config.md 1.35).
// The script owns the settings (~/.config/text-rendering.conf); this mirrors them, refreshing when that file changes.
// Turning stem darkening on/off restarts Quickshell (and Asyar) so they pick it up, which closes the panel.
Singleton {
    id: tr

    readonly property string bin: Quickshell.env("HOME") + "/.local/bin/text-rendering"
    readonly property string confFile: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
                                       + "/text-rendering.conf"

    property string smoothing: "grayscale"     // "grayscale" | "subpixel"
    property bool stem: true

    readonly property string summary: (smoothing === "subpixel" ? "Subpixel" : "Grayscale")
                                      + (stem ? " · Stem darkening" : "")

    function setSmoothing(mode) {
        if (mode === smoothing) return;
        smoothing = mode;
        settle.restart();
        Quickshell.execDetached([bin, "smoothing", mode]);
    }
    function toggleStem() {
        stem = !stem;
        settle.restart();
        Quickshell.execDetached([bin, "stem", stem ? "on" : "off"]);
    }

    // Ignore reads for a moment after a click, so the optimistic state doesn't flicker back
    Timer { id: settle; interval: 1500; onTriggered: tr.refresh() }

    function refresh() { if (!poll.running) poll.running = true; }

    Process {
        id: poll
        command: [tr.bin, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (settle.running) return;
                try {
                    const s = JSON.parse(text);
                    tr.smoothing = s.smoothing;
                    tr.stem = s.stem;
                } catch (e) {}
            }
        }
    }

    FileView {
        path: tr.confFile
        watchChanges: true
        onFileChanged: tr.refresh()
    }

    Component.onCompleted: refresh()
}
