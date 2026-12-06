pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// AirPods state and controls from Pods' podsd daemon (~/config.md 1.21). The daemon keeps its whole state as one
// line of JSON in $XDG_STATE_HOME/pods/status.json (removed when it stops) and takes changes via `pods set`.
// Keys: ~/.local/share/pods/app/current/plugin/README.md and github.com/superultrainc/pods knowledge/pods-status-schema.md
Singleton {
    id: pods

    readonly property string statusFile:
        (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/pods/status.json"

    property var status: null                                   // parsed status.json, null while podsd is down
    readonly property bool running: status !== null
    readonly property bool connected: status?.connected === true // the control link, not just Bluetooth
    readonly property string name: status?.device_name || status?.model_name || "AirPods"
    readonly property bool isHeadset: status?.is_headset === true

    // Batteries: { level: 0-100 or -1 when unknown, charging, inEar }
    function battery(b) {
        return b?.available === true ? { level: b.level, charging: b.charging === true, inEar: b.in_ear === true }
                                     : { level: -1, charging: false, inEar: false };
    }
    readonly property var left: battery(status?.left)
    readonly property var right: battery(status?.right)
    readonly property var caseBattery: battery(status?.case)
    readonly property var headset: battery(status?.headset)

    // Listening mode: "off" | "anc" | "transparency" | "adaptive" ("" while unknown)
    readonly property string mode: ["off", "anc", "transparency", "adaptive"][status?.noise_mode] ?? ""
    readonly property int adaptiveLevel: status?.adaptive_noise_level ?? 50
    readonly property bool conversation: status?.conversational_awareness === true
    readonly property bool oneBudAnc: status?.one_bud_anc_mode === true
    // Ear detection: "one" | "both" | "off" (which removal pauses media)
    readonly property string earDetection: ["one", "both", "off"][status?.ear_detection_behavior ?? 0] ?? "one"

    // What this model can do (a missing supports_* key falls back like Pods' own panel does)
    readonly property bool hasNoiseControl: status?.supports_noise_control ?? true
    readonly property bool hasOff: status?.supports_noise_off ?? true
    readonly property bool hasAdaptive: status?.supports_adaptive ?? (status?.is_pro_series === true)
    readonly property bool hasConversation: status?.supports_conversational_awareness ?? (status?.is_pro_series === true)
    readonly property bool hasOneBudAnc: status?.supports_one_bud_anc ?? (status?.is_pro_series === true)
    readonly property bool hasEarDetection: (status?.model_int ?? 0) !== 0

    function set(key, value) { Quickshell.execDetached(["pods", "set", key, String(value)]); }
    function setMode(m) { set("noise", m); }
    function setConversation(on) { set("conversational_awareness", on); }
    function setOneBudAnc(on) { set("one_bud_anc", on); }
    function setEarDetection(v) { set("ear_detection", v); }
    // Slider drags send at most one level every 100 ms, always ending on the last one
    property int pendingLevel: -1
    function setAdaptiveLevel(n) {
        pendingLevel = Math.round(Math.max(0, Math.min(100, n)));
        if (!levelThrottle.running) levelThrottle.start();
    }
    Timer {
        id: levelThrottle
        interval: 100
        onTriggered: if (pods.pendingLevel >= 0) { pods.set("adaptive_level", pods.pendingLevel); pods.pendingLevel = -1; }
    }

    function parse(text) {
        try {
            const s = JSON.parse(text);
            pods.status = s?.schema_version === 1 ? s : null;
        } catch (e) {
            pods.status = null;
        }
    }

    FileView {
        id: file
        path: pods.statusFile
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: pods.parse(text())
        onLoadFailed: pods.status = null
    }
    // The daemon writes the file late at start and deletes it on stop; catch either if the watch misses it
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: file.reload()
    }
}
