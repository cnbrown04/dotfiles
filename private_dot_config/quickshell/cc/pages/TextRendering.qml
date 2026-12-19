// Text Rendering (TextRendering.qml -> text-rendering): font smoothing and stem darkening.
import QtQuick
import QtQuick.Layouts
import qs
import qs.cc

CcPage {
    id: page

    title: "Text Rendering"
    showSwitch: false

    CcText { kind: "section"; text: "Font Smoothing"; Layout.leftMargin: 6; Layout.topMargin: 4 }

    CcListRow {
        code: 0xF0284  // format-text
        title: "Grayscale"
        subtitle: "Like GNOME and macOS"
        current: TextRendering.smoothing === "grayscale"
        onClicked: TextRendering.setSmoothing("grayscale")
    }
    CcListRow {
        code: 0xF0284  // format-text
        title: "Subpixel (RGB)"
        subtitle: "Sharper on LCDs, color fringes up close"
        current: TextRendering.smoothing === "subpixel"
        onClicked: TextRendering.setSmoothing("subpixel")
    }

    CcDivider { Layout.topMargin: 2 }

    CcSwitchRow {
        code: 0xF0264  // format-bold
        label: "Stem Darkening"
        checked: TextRendering.stem
        onToggled: TextRendering.toggleStem()
    }
    CcText {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        Layout.rightMargin: 6
        Layout.bottomMargin: 4
        kind: "hint"
        wrapMode: Text.WordWrap
        text: "Heavier, macOS-like strokes. Applies to apps opened after the change; switching it restarts the bar and Asyar."
    }
}
