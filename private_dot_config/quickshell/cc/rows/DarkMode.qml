import qs
import qs.cc

CcRow {
    code: 0xF050E  // theme-light-dark
    title: "Dark Mode"
    subtitle: Appearance.dark ? "On" : "Off"
    checked: Appearance.dark
    onToggled: Appearance.toggle()
}
