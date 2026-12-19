import qs
import qs.cc

CcRow {
    code: 0xF0284  // format-text
    title: "Text Rendering"
    subtitle: TextRendering.summary
    checked: TextRendering.stem
    page: "TextRendering"
    onToggled: TextRendering.toggleStem()
}
