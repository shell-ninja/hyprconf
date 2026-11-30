import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    property int borderSize: 2
    property int roundingSize: 14
    property color glowColor: "#64aac4"
    property real cursorX: -9999
    property real cursorY: -9999
    property bool hasCursor: false
    property int _refreshTick: 0
    readonly property bool windowSpotlightEnabled: SpotlightConfig.hyprWindows

    onWindowSpotlightEnabledChanged: {
        if (!windowSpotlightEnabled) {
            root.hasCursor = false
            root.cursorX = -9999
            root.cursorY = -9999
        } else {
            Hyprland.refreshToplevels()
            root._refreshTick++
        }
    }

    function parseThemeColors(raw) {
        if (!raw || !raw.trim()) return
        try {
            var c = JSON.parse(raw.trim())
            if (c.primary) root.glowColor = c.primary
            else if (c.accent) root.glowColor = c.accent
            else if (c.active_border_color) root.glowColor = c.active_border_color
            else if (c.foreground) root.glowColor = c.foreground
        } catch (e) {}
    }

    function parseConfigsLua(raw) {
        if (!raw || !raw.trim()) return
        var mb = raw.match(/\bborder\s*=\s*([0-9]+)/)
        if (mb && mb[1]) {
            var bv = parseInt(mb[1], 10)
            if (!isNaN(bv)) root.borderSize = Math.max(0, Math.min(20, bv))
        }
        var mr = raw.match(/\brounding\s*=\s*([0-9]+)/)
        if (mr && mr[1]) {
            var rv = parseInt(mr[1], 10)
            if (!isNaN(rv)) root.roundingSize = Math.max(0, Math.min(40, rv))
        }
    }

    FileView {
        id: colorsWatcher
        path: root.homeDir + "/.hyprconf/quickshell/colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseThemeColors(text())
    }

    FileView {
        id: hyprConfigsWatcher
        path: root.homeDir + "/.hyprconf/hypr/configs/configs.lua"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.parseConfigsLua(text())
    }

    // Persistent UNIX-socket cursor watcher (zero forks, ~0.0% idle CPU; stopped when disabled)
    Process {
        id: cursorWatchProc
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/window-cursor-watch.py"]
        running: root.windowSpotlightEnabled
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(line) {
                if (!line) return
                var parts = line.trim().split(/\s+/)
                if (parts.length >= 2) {
                    var nx = parseFloat(parts[0])
                    var ny = parseFloat(parts[1])
                    if (!isNaN(nx) && !isNaN(ny)) {
                        root.cursorX = nx
                        root.cursorY = ny
                        root.hasCursor = true
                    }
                }
            }
        }
    }

    Timer {
        id: toplevelRefreshTimer
        interval: 24
        repeat: false
        onTriggered: {
            Hyprland.refreshToplevels()
            root._refreshTick++
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (!root.windowSpotlightEnabled || !ev || !ev.name) return
            var n = ev.name
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2" ||
                n === "changefloatingmode" || n === "fullscreen" || n === "workspace" ||
                n === "workspacev2" || n === "focusedmon" || n === "activewindow" || n === "activewindowv2") {
                toplevelRefreshTimer.restart()
            }
        }
    }

    // Signed distance from point p to the perimeter of a box [bx, by, bw, bh]
    function distToBoxPerimeter(px, py, bx, by, bw, bh) {
        var cx = bx + bw * 0.5
        var cy = by + bh * 0.5
        var dx = Math.abs(px - cx) - bw * 0.5
        var dy = Math.abs(py - cy) - bh * 0.5
        var outside = Math.sqrt(Math.max(dx, 0) * Math.max(dx, 0) + Math.max(dy, 0) * Math.max(dy, 0))
        var inside = Math.min(Math.max(dx, dy), 0)
        return Math.abs(outside + inside)
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property var hyprMon: Hyprland.monitorFor(win.screen)
            readonly property int activeWsId: (hyprMon && hyprMon.activeWorkspace) ? hyprMon.activeWorkspace.id : -1
            readonly property real monX: (hyprMon && hyprMon.x !== undefined) ? hyprMon.x : 0
            readonly property real monY: (hyprMon && hyprMon.y !== undefined) ? hyprMon.y : 0

            readonly property real localCursorX: root.cursorX - win.monX
            readonly property real localCursorY: root.cursorY - win.monY

            readonly property var monitorWindows: {
                var _tick = root._refreshTick
                var _curX = root.cursorX
                var _curY = root.cursorY
                var tls = (Hyprland.toplevels && Hyprland.toplevels.values) ? Hyprland.toplevels.values : []
                var wsId = win.activeWsId
                var bs = root.borderSize
                if (bs <= 0 || wsId < 0) return []

                var out = []
                var floatingBoxes = []
                var rawItems = []

                for (var i = 0; i < tls.length; i++) {
                    var tl = tls[i]
                    if (!tl || !tl.lastIpcObject) continue
                    var ipc = tl.lastIpcObject
                    var wId = (ipc.workspace && ipc.workspace.id !== undefined) ? ipc.workspace.id : -999
                    if (wId !== wsId) continue
                    if (ipc.hidden) continue
                    if ((ipc.fullscreen !== undefined && ipc.fullscreen > 0) ||
                        (ipc.fullscreenClient !== undefined && ipc.fullscreenClient > 0)) {
                        return []
                    }
                    if (!ipc.at || ipc.at.length < 2 || !ipc.size || ipc.size.length < 2) continue
                    var wx = ipc.at[0] - win.monX - bs
                    var wy = ipc.at[1] - win.monY - bs
                    var ww = ipc.size[0] + bs * 2
                    var wh = ipc.size[1] + bs * 2
                    if (ww <= 4 || wh <= 4) continue

                    var fl = Boolean(ipc.floating)
                    var fhid = (ipc.focusHistoryID !== undefined) ? parseInt(ipc.focusHistoryID, 10) : 999
                    var item = {
                        address: String(tl.address || ipc.address || i),
                        x: wx,
                        y: wy,
                        w: ww,
                        h: wh,
                        floating: fl,
                        focusHistoryID: isNaN(fhid) ? 999 : fhid
                    }
                    rawItems.push(item)
                    if (fl) floatingBoxes.push(item)
                }

                // Draw tiled first, floating in stacking order (higher focusHistoryID underneath)
                rawItems.sort(function(a, b) {
                    if (a.floating !== b.floating) return a.floating ? 1 : -1
                    return b.focusHistoryID - a.focusHistoryID
                })

                var cx = win.localCursorX
                var cy = win.localCursorY

                for (var j = 0; j < rawItems.length; j++) {
                    var it = rawItems[j]
                    var occluded = false
                    if (!it.floating && root.hasCursor) {
                        for (var f = 0; f < floatingBoxes.length; f++) {
                            var fb = floatingBoxes[f]
                            if (cx >= fb.x + 2 && cx <= fb.x + fb.w - 2 &&
                                cy >= fb.y + 2 && cy <= fb.y + fb.h - 2) {
                                occluded = true
                                break
                            }
                        }
                    }
                    it.occluded = occluded
                    out.push(it)
                }
                return out
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "hyprconf-window-spotlight"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}
            color: "transparent"
            visible: root.windowSpotlightEnabled && root.hasCursor && root.borderSize > 0 && monitorWindows.length > 0

            Repeater {
                model: win.monitorWindows

                delegate: Item {
                    id: winSlot
                    required property var modelData
                    x: modelData.x
                    y: modelData.y
                    width: modelData.w
                    height: modelData.h

                    readonly property real spotRadius: 175
                    readonly property real perimDist: root.hasCursor
                        ? root.distToBoxPerimeter(win.localCursorX, win.localCursorY, x, y, width, height)
                        : 9999
                    readonly property bool nearBorder: root.windowSpotlightEnabled && !modelData.occluded && perimDist <= (spotRadius * 0.72)

                    property real _strength: nearBorder ? 1.0 : 0.0
                    Behavior on _strength {
                        NumberAnimation {
                            duration: winSlot.nearBorder ? 100 : 190
                            easing.type: Easing.OutCubic
                        }
                    }

                    ShaderEffect {
                        anchors.fill: parent
                        visible: root.windowSpotlightEnabled && root.hasCursor && width > 4 && height > 4 && winSlot._strength > 0.002

                        readonly property real w: width
                        readonly property real h: height
                        readonly property real radius: root.roundingSize > 0 ? (root.roundingSize + root.borderSize) : 0
                        readonly property real borderWidth: Math.max(1.8, root.borderSize + 0.5)
                        readonly property real spotRadius: winSlot.spotRadius
                        readonly property real strength: winSlot._strength
                        readonly property real innerWash: 0.0
                        readonly property color glowColor: root.glowColor
                        readonly property vector4d mousePx: Qt.vector4d(
                            win.localCursorX - winSlot.x,
                            win.localCursorY - winSlot.y,
                            0.0,
                            0.0
                        )

                        vertexShader: Qt.resolvedUrl("spotlight.vert.qsb")
                        fragmentShader: Qt.resolvedUrl("spotlight.frag.qsb")
                    }
                }
            }
        }
    }
}
