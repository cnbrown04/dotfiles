// AirPods (while connected): batteries, listening mode, Adaptive level, Conversation Awareness, One-Bud ANC, ear
// detection. Data from AirPods.qml (Pods' podsd).
import QtQuick
import QtQuick.Layouts
import qs
import qs.cc

CcModule {
    id: mod

    property var cc
    readonly property bool available: AirPods.connected

    shown: cc.open
    padding: 10

    // Listening-mode button: circle + caption underneath
    component ModeButton: ColumnLayout {
        id: modeBtn

        property int code
        property string label
        property string mode            // Pods' noise value for this mode

        Layout.fillWidth: true
        Layout.preferredWidth: 1        // equal widths
        spacing: 4

        // Keyboard navigation (ControlCenter.qml)
        readonly property bool ccNav: true
        readonly property int navRadius: 12
        function navActivate() { AirPods.setMode(mode); }
        function navToggle() { AirPods.setMode(mode); }

        CcToggle {
            Layout.alignment: Qt.AlignHCenter
            size: 36
            code: modeBtn.code
            checked: AirPods.mode === modeBtn.mode
            onClicked: AirPods.setMode(modeBtn.mode)
        }
        CcText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: modeBtn.label
            color: AirPods.mode === modeBtn.mode ? Theme.panelFg : Theme.altFg
            font.pixelSize: 10
        }
    }

    ColumnLayout {
        width: parent.width
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            CcToggle {
                size: 32
                interactive: false
                checked: true
                code: AirPods.isHeadset ? 0xF02CB : 0xF184F  // headphones / earbuds
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                CcText { Layout.fillWidth: true; kind: "heading"; text: AirPods.name }
                CcText {
                    Layout.fillWidth: true
                    kind: "caption"
                    function fmt(label, b) {
                        return b.level < 0 ? "" : label + " " + b.level + "%" + (b.charging ? "⚡" : "");
                    }
                    text: (AirPods.isHeadset ? fmt("Battery", AirPods.headset)
                        : [fmt("L", AirPods.left), fmt("R", AirPods.right), fmt("Case", AirPods.caseBattery)]
                            .filter(s => s !== "").join("  ")) || "Connected"
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: AirPods.hasNoiseControl
            spacing: 4

            ModeButton { code: 0xF10D3; label: "Off"; mode: "off"; visible: AirPods.hasOff }                 // circle-off-outline
            ModeButton { code: 0xF02CB; label: "Noise Cancel"; mode: "anc" }                                 // headphones
            ModeButton { code: 0xF07C5; label: "Transparency"; mode: "transparency" }                        // ear-hearing
            ModeButton { code: 0xF0068; label: "Adaptive"; mode: "adaptive"; visible: AirPods.hasAdaptive }  // auto-fix
        }

        // Adaptive noise level: more transparency (left) ↔ more noise cancellation (right)
        CcSlider {
            Layout.fillWidth: true
            visible: AirPods.hasAdaptive && AirPods.mode === "adaptive"
            code: 0xF0068  // auto-fix
            value: (AirPods.pendingLevel >= 0 ? AirPods.pendingLevel : AirPods.adaptiveLevel) / 100
            onMoved: v => AirPods.setAdaptiveLevel(v * 100)
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            CcSwitchRow {
                visible: AirPods.hasConversation
                code: 0xF05CB  // account-voice
                label: "Conversation Awareness"
                checked: AirPods.conversation
                onToggled: AirPods.setConversation(!AirPods.conversation)
            }
            CcSwitchRow {
                visible: AirPods.hasOneBudAnc
                code: 0xF1852  // earbuds-outline
                label: "One-Bud ANC"
                checked: AirPods.oneBudAnc
                onToggled: AirPods.setOneBudAnc(!AirPods.oneBudAnc)
            }

            // Ear detection: click (or Enter/Space) steps through what pauses media
            RowLayout {
                id: earRow

                readonly property var steps: ["one", "both", "off"]
                readonly property var captions: ({ one: "One Bud Out", both: "Both Out", off: "Never" })
                function next() {
                    AirPods.setEarDetection(steps[(steps.indexOf(AirPods.earDetection) + 1) % steps.length]);
                }

                readonly property bool ccNav: true
                readonly property int navRadius: Theme.rowRadius
                function navActivate() { next(); }
                function navToggle() { next(); }

                visible: AirPods.hasEarDetection
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.preferredHeight: 32
                spacing: 8

                Glyph { code: 0xF03E4; size: 16; color: Theme.accent }  // pause
                CcText { Layout.fillWidth: true; text: "Pause Media When" }
                CcText {
                    kind: "caption"
                    text: earRow.captions[AirPods.earDetection] ?? ""
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: earRow.next()
                    }
                }
            }
        }
    }
}
