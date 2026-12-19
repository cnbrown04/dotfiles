// Text in the Control Center's type styles, one line (titles never wrap; set wrapMode for body paragraphs).
//   kind: "title" (page headers) | "heading" (row titles, bold) | "body" | "section" (module labels, same size as headings)
//         | "caption" (state under a title) | "hint" (dim notes)
import QtQuick
import qs

Text {
    property string kind: "body"

    color: kind === "caption" ? Theme.altFg : kind === "hint" ? Theme.dim : Theme.panelFg
    font.family: Theme.font
    font.pixelSize: kind === "title" ? Theme.fontTitle
                  : kind === "caption" || kind === "hint" ? Theme.fontCaption
                  : Theme.fontSizeSmall   // headings, sections, body: 12px (9px caps), was 13 until 2026-12-19
    font.weight: kind === "title" || kind === "heading" || kind === "section" ? Font.DemiBold : Font.Normal
    elide: Text.ElideRight
}
