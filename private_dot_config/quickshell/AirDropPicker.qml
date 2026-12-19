// AirDrop receiver picker sheet (replaces vicinae dmenu for airdrop-send).
// A centered MacTahoe-style sheet on the focused monitor over a light scrim: AirDrop badge,
// list of discovered devices, Cancel / Send buttons, plus Up/Down/Enter/Escape navigation.
// Blurred by the airdrop-picker-blur layer rule (ignore_alpha above the scrim's 22%).
// Invoked by airdropd:  qs ipc call airdrop pick '<json>' '<reply-fifo>'
// Preview:              qs ipc call airdrop preview
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: root

    property bool open: false
    property var items: []          // [{ id: string, label: string }]
    property int selectedIndex: 0
    property string replyPath: ""
    property bool previewing: false

    function finish(chosenId) {
        if (!open) return;
        const target = replyPath;
        const wasPreview = previewing;
        open = false;
        previewing = false;
        replyPath = "";
        if (!wasPreview && target !== "") {
            replyProc.command = ["sh", "-c", "printf '%s' \"$1\" > \"$2\"", "--", chosenId ? (chosenId + "\n") : "", target];
            replyProc.running = true;
        }
    }

    Process { id: replyProc }

    IpcHandler {
        target: "airdrop"

        function pick(itemsJson: string, fifoPath: string): void {
            // If a previous picker was still open, cancel it cleanly before opening the new one
            if (root.open) root.finish("");
            let parsed = [];
            try { parsed = JSON.parse(itemsJson); } catch (e) { parsed = []; }
            if (!Array.isArray(parsed) || parsed.length === 0) {
                if (fifoPath) {
                    replyProc.command = ["sh", "-c", "printf '' > \"$1\"", "--", fifoPath];
                    replyProc.running = true;
                }
                return;
            }
            root.previewing = false;
            root.items = parsed;
            root.selectedIndex = 0;
            root.replyPath = fifoPath;
            root.open = true;
        }

        function cancel(): void {
            root.finish("");
        }

        function preview(): void {
            if (root.open && root.previewing) {
                root.finish("");
                return;
            }
            root.previewing = true;
            root.items = [
                { id: "preview-1", label: "Caleb's iPhone" },
                { id: "preview-2", label: "MacBook Pro" },
            ];
            root.selectedIndex = 0;
            root.replyPath = "";
            root.open = true;
        }
    }

    PanelWindow {
        id: win

        readonly property var focusedScreen: {
            const name = Hyprland.focusedMonitor?.name;
            return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        }

        screen: focusedScreen
        visible: root.open || sheet.opacity > 0
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-airdrop-picker"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        Connections {
            target: root
            function onOpenChanged() {
                if (root.open) keyScope.forceActiveFocus();
            }
        }

        // Scrim (kept under the blur rule's ignore_alpha, so the desktop behind stays sharp)
        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: root.open ? 0.22 : 0
            Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: root.finish("")
            }
        }

        Item {
            id: sheet

            width: 372
            height: column.implicitHeight + 2 * 24
            x: Math.round((win.width - width) / 2)
            y: Math.round((win.height - height) / 2.4)

            opacity: 0
            scale: 0.92
            states: State {
                name: "open"
                when: root.open
                PropertyChanges { target: sheet; opacity: 1; scale: 1 }
            }
            transitions: [
                Transition {
                    to: "open"
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; duration: 180; easing.type: Easing.OutCubic }
                        NumberAnimation { property: "scale"; duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.3 }
                    }
                },
                Transition {
                    from: "open"
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; duration: 160; easing.type: Easing.InCubic }
                        NumberAnimation { property: "scale"; duration: 180; easing.type: Easing.InCubic }
                    }
                }
            ]

            FocusScope {
                id: keyScope
                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: root.finish("")
                Keys.onReturnPressed: {
                    const item = root.items[root.selectedIndex];
                    if (item) root.finish(item.id);
                }
                Keys.onEnterPressed: {
                    const item = root.items[root.selectedIndex];
                    if (item) root.finish(item.id);
                }
                Keys.onUpPressed: {
                    if (root.items.length > 0)
                        root.selectedIndex = (root.selectedIndex - 1 + root.items.length) % root.items.length;
                }
                Keys.onDownPressed: {
                    if (root.items.length > 0)
                        root.selectedIndex = (root.selectedIndex + 1) % root.items.length;
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_K && root.items.length > 0) {
                        root.selectedIndex = (root.selectedIndex - 1 + root.items.length) % root.items.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_J && root.items.length > 0) {
                        root.selectedIndex = (root.selectedIndex + 1) % root.items.length;
                        event.accepted = true;
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.windowRadius
                color: Theme.popoverBg
                border.width: 1
                border.color: Theme.popoverBorder

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theme.windowRadius - 1
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.popoverRim
                }
            }

            Column {
                id: column
                x: 24
                y: 24
                width: parent.width - 48
                spacing: 0

                // AirDrop badge
                Item {
                    width: parent.width
                    height: 56

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 56
                        height: 56
                        radius: Theme.radius
                        color: Theme.moduleBg
                        border.width: 1
                        border.color: Theme.divider

                        Glyph {
                            anchors.centerIn: parent
                            code: 0xF0003          // nf-md-access_point (matches Control Center AirDrop)
                            size: 28
                            color: Theme.panelFg
                        }
                    }
                }

                Item { width: 1; height: 14 }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "AirDrop"
                    color: Theme.panelFg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontTitle
                    font.weight: Font.DemiBold
                }

                Item { width: 1; height: 4 }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.items.length === 1
                        ? "Send to 1 device"
                        : `Send to… (${root.items.length} devices)`
                    color: Theme.altFg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontBody
                }

                Item { width: 1; height: 16 }

                // Device list
                Column {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: root.items

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index

                            readonly property bool selected: index === root.selectedIndex

                            width: parent.width
                            height: 40
                            radius: Theme.rowRadius
                            color: rowArea.pressed ? Theme.rowPressed
                                : selected ? Theme.hoverFill
                                : rowArea.containsMouse ? Theme.rowHover
                                : Theme.moduleBg
                            border.width: 1
                            border.color: selected ? Theme.focusRing : Theme.moduleBorder
                            Behavior on color { ColorAnimation { duration: 100 } }
                            Behavior on border.color { ColorAnimation { duration: 100 } }

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 10

                                Glyph {
                                    code: 0xF011C          // nf-md-cellphone_wireless
                                    size: 16
                                    color: row.selected ? Theme.panelFg : Theme.altFg
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    width: parent.width - 26
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: row.modelData.label
                                    color: row.selected ? Theme.panelFg : Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontBody
                                    font.weight: row.selected ? Font.DemiBold : Font.Normal
                                }
                            }

                            MouseArea {
                                id: rowArea
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.selectedIndex = row.index
                                onClicked: root.finish(row.modelData.id)
                            }
                        }
                    }
                }

                Item { width: 1; height: 18 }

                // Cancel / Send buttons
                Row {
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        width: (parent.width - parent.spacing) / 2
                        height: Theme.buttonHeight
                        radius: Theme.radiusSmall
                        color: cancelArea.pressed ? Theme.controlPressed : cancelArea.containsMouse ? Theme.controlHover : Theme.control
                        Behavior on color { ColorAnimation { duration: 100 } }
                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: Theme.panelFg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontBody
                        }
                        MouseArea {
                            id: cancelArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.finish("")
                        }
                    }

                    Rectangle {
                        width: (parent.width - parent.spacing) / 2
                        height: Theme.buttonHeight
                        radius: Theme.radiusSmall
                        color: Theme.accent
                        opacity: sendArea.pressed ? 0.8 : sendArea.containsMouse ? 0.92 : 1
                        Behavior on opacity { NumberAnimation { duration: 100 } }
                        Text {
                            anchors.centerIn: parent
                            text: "Send"
                            color: Theme.accentFg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontBody
                            font.weight: Font.DemiBold
                        }
                        MouseArea {
                            id: sendArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                const item = root.items[root.selectedIndex];
                                if (item) root.finish(item.id);
                            }
                        }
                    }
                }
            }
        }
    }
}
