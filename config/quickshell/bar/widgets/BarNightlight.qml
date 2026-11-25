import QtQuick
import ".."

Pill {
    id: rootPill
    clickable: true
    hPad: 10
    readonly property bool isActive: (typeof bar !== "undefined" && bar && bar.nightLight)
    customBg: isActive ? Theme.alpha(Theme.accent, 0.16) : (hovered ? Theme.alpha(Theme.surface, 0.90) : "transparent")
    customBorder: isActive ? Theme.alpha(Theme.accent, 0.45) : "transparent"

    SvgIcon {
        name: "moonStar"
        size: 15
        color: rootPill.isActive ? Theme.accent : (rootPill.hovered ? Theme.accent : rootPill.fgColor)
        Behavior on color { ColorAnimation { duration: 140 } }
    }
    onClicked: if (typeof bar !== "undefined" && bar) bar.toggleNightLight()
}

