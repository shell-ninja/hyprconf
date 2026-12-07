//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

Scope {
    id: root

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    readonly property string userConfigPath: homeDir + "/.local/share/hyprconf/widgets.json"
    readonly property string fallbackConfigPath: homeDir + "/.hyprconf/quickshell/widgets/widgets.json"
    property bool usingFallbackConfig: false
    property var widgetsConfig: ({})

    function parseWidgetsText(txt) {
        if (!txt || txt.trim().length === 0) return
        try {
            root.widgetsConfig = JSON.parse(txt.trim())
        } catch(e) {
            console.log("[Widgets] Error parsing widgets.json:", e)
        }
    }

    // Zero-fork reactive config reader via native FileView
    FileView {
        id: configFileView
        path: root.userConfigPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.usingFallbackConfig = false
            root.parseWidgetsText(text())
        }
        onLoadFailed: {
            root.usingFallbackConfig = true
            fallbackFileView.reload()
        }
    }

    FileView {
        id: fallbackFileView
        path: root.fallbackConfigPath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            if (root.usingFallbackConfig) root.parseWidgetsText(text())
        }
    }

    function reloadConfig() {
        configFileView.reload()
        if (root.usingFallbackConfig) fallbackFileView.reload()
    }

    function persistWidgetsConfig(cfg) {
        if (!cfg) return
        var py = "import os, sys\nfor p in [os.path.expanduser('~/.local/share/hyprconf/widgets.json'), os.path.expanduser('~/.hyprconf/quickshell/widgets/widgets.json')]:\n    os.makedirs(os.path.dirname(p), exist_ok=True)\n    with open(p, 'w', encoding='utf-8') as f: f.write(sys.argv[1])"
        Quickshell.execDetached(["python3", "-c", py, JSON.stringify(cfg, null, 2)])
    }

    // Native IPC Handler
    IpcHandler {
        target: "widgets"
        function reloadConfig() {
            root.reloadConfig()
        }
        function setConfig(jsonStr: string) {
            if (jsonStr && jsonStr.length > 0) {
                try {
                    root.widgetsConfig = JSON.parse(jsonStr)
                } catch(e) {
                    console.log("[Widgets] Error parsing setConfig JSON:", e)
                }
            }
        }
        function toggle() {
            if (root.widgetsConfig) {
                var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                copy.enabled = !copy.enabled
                root.widgetsConfig = copy
                root.persistWidgetsConfig(copy)
            }
        }
        function disable() {
            if (root.widgetsConfig) {
                var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                copy.enabled = false
                root.widgetsConfig = copy
                root.persistWidgetsConfig(copy)
            }
        }
        function enable() {
            if (root.widgetsConfig) {
                var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                copy.enabled = true
                root.widgetsConfig = copy
                root.persistWidgetsConfig(copy)
            }
        }
        function openMenu(mx: int, my: int) {
            root.openDesktopMenu(mx, my)
        }
        function closeMenu() {
            root.closeDesktopMenu()
        }
    }

    readonly property bool layerActive: Boolean(root.widgetsConfig && root.widgetsConfig.enabled === true)
    readonly property bool hasAnyWidget: {
        if (!root.layerActive || !root.widgetsConfig || !root.widgetsConfig.widgets) return false
        var w = root.widgetsConfig.widgets
        return Boolean(
            (w.clock && w.clock.enabled !== false) ||
            (w.visualizer && w.visualizer.enabled !== false) ||
            (w.system_monitor && w.system_monitor.enabled !== false) ||
            (w.audio_player && w.audio_player.enabled !== false) ||
            (w.weather && w.weather.enabled !== false)
        )
    }
    property bool desktopMenuOpen: false
    property bool desktopMenuVisible: false
    property bool ideDropdownOpen: false
    property bool ideSubmenuVisible: false
    property bool ideTriggerHovered: false
    property bool ideSubmenuHovered: false
    property real menuX: 0
    property real menuY: 0
    property real ideRowOffsetY: 168
    property var installedIdes: []

    Timer {
        id: menuRevealTimer
        interval: 16
        onTriggered: {
            if (root.desktopMenuOpen) {
                root.desktopMenuVisible = true
            }
        }
    }

    Timer {
        id: ideSubRevealTimer
        interval: 16
        onTriggered: {
            if (root.desktopMenuOpen && root.desktopMenuVisible && root.ideDropdownOpen) {
                root.ideSubmenuVisible = true
            }
        }
    }

    Timer {
        id: ideCloseTimer
        interval: 260
        onTriggered: {
            if (!root.ideTriggerHovered && !root.ideSubmenuHovered) {
                root.closeIdeSubmenu()
            }
        }
    }

    Timer {
        id: ideSubCloseTimer
        interval: 165
        onTriggered: {
            if (!root.ideSubmenuVisible) {
                root.ideDropdownOpen = false
            }
        }
    }

    Timer {
        id: menuCloseTimer
        interval: 165
        onTriggered: {
            if (!root.desktopMenuVisible) {
                root.desktopMenuOpen = false
                root.ideDropdownOpen = false
                root.ideSubmenuVisible = false
            }
        }
    }

    function openDesktopMenu(mx, my) {
        menuCloseTimer.stop()
        menuRevealTimer.stop()
        ideSubRevealTimer.stop()
        ideCloseTimer.stop()
        ideSubCloseTimer.stop()
        root.ideDropdownOpen = false
        root.ideSubmenuVisible = false
        root.ideTriggerHovered = false
        root.ideSubmenuHovered = false
        root.desktopMenuVisible = false
        root.menuX = mx
        root.menuY = my
        if (!root.desktopMenuOpen) {
            root.desktopMenuOpen = true
        }
        if (!ideScanProc.running) ideScanProc.running = true
        menuRevealTimer.restart()
    }

    function closeDesktopMenu() {
        menuRevealTimer.stop()
        ideSubRevealTimer.stop()
        ideCloseTimer.stop()
        ideSubCloseTimer.stop()
        root.ideTriggerHovered = false
        root.ideSubmenuHovered = false
        root.ideSubmenuVisible = false
        if (!root.desktopMenuOpen && !root.desktopMenuVisible) return
        root.desktopMenuVisible = false
        menuCloseTimer.restart()
    }

    function openIdeSubmenu() {
        ideCloseTimer.stop()
        ideSubCloseTimer.stop()
        if (!root.desktopMenuOpen || !root.desktopMenuVisible) return
        if (!root.ideDropdownOpen) {
            root.ideSubmenuVisible = false
            root.ideDropdownOpen = true
            ideSubRevealTimer.restart()
        } else {
            root.ideSubmenuVisible = true
        }
    }

    function closeIdeSubmenu() {
        ideSubRevealTimer.stop()
        ideSubCloseTimer.stop()
        if (!root.ideDropdownOpen && !root.ideSubmenuVisible) return
        root.ideSubmenuVisible = false
        ideSubCloseTimer.restart()
    }

    readonly property string codeIconSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>')
    readonly property string chevronSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 18 15 12 9 6"/></svg>')

    Process {
        id: ideScanProc
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/ide-scan.py", "--menu"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(this.text.trim())
                    if (parsed && Array.isArray(parsed.ides)) {
                        root.installedIdes = parsed.ides
                    }
                } catch(e) {}
            }
        }
    }

    Component.onCompleted: ideScanProc.running = true

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property var desktopMenuActions: {
        var items = [
            { label: "Window Overview", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="8" height="8" rx="1.5"/><rect x="13" y="3" width="8" height="8" rx="1.5"/><rect x="3" y="13" width="8" height="8" rx="1.5"/><rect x="13" y="13" width="8" height="8" rx="1.5"/></svg>'), action: "overview" },
            { label: "Change Wallpaper", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="3"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="M21 15l-5-5L5 21"/></svg>'), action: "wallpaper" },
            { separator: true },
            { label: "File Manager", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/></svg>'), action: "files" },
            { label: "Browser", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><line x1="3" y1="12" x2="21" y2="12"/><path d="M12 3a14.5 14.5 0 0 0 0 18 14.5 14.5 0 0 0 0-18z"/></svg>'), action: "browser" },
            { label: "Terminal", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/></svg>'), action: "terminal" }
        ]

        if (root.installedIdes && root.installedIdes.length === 1) {
            var single = root.installedIdes[0]
            items.push({
                label: "Open " + (single.name || "IDE"),
                icon: (single.icon_path && single.icon_path.length > 0) ? single.icon_path : root.codeIconSvg,
                action: "open_ide",
                ideData: single
            })
        } else if (root.installedIdes && root.installedIdes.length > 1) {
            items.push({
                label: "Open IDE",
                icon: root.codeIconSvg,
                action: "toggle_ide_dropdown",
                hasDropdown: true
            })
        }

        items.push(
            { label: "Screenshot & Record", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/></svg>'), action: "screenshot" },
            { separator: true },
            { label: "Display Settings", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>'), action: "display" },
            { label: "Pkg Updater", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"/><polyline points="3.27 6.96 12 12.01 20.73 6.96"/><line x1="12" y1="22.08" x2="12" y2="12"/></svg>'), action: "updater" },
            { label: "Settings Studio", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>'), action: "settings" },
            { separator: true },
            { label: "Refresh", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M2.5 22v-6h6M2 11.5a10 10 0 0 1 18.8-4.3M22 12.5a10 10 0 0 1-18.8 4.2"/></svg>'), action: "reload" }
        )
        return items
    }

    function launchIde(ideItem) {
        root.closeDesktopMenu()
        if (!ideItem || !ideItem.exec_cmd) return
        var shDir = root.homeDir + "/.hyprconf/hypr/scripts/sh"
        Quickshell.execDetached([
            shDir + "/ide.sh",
            "--launch",
            String(ideItem.id || ideItem.cmd || "ide"),
            String(ideItem.name || "IDE"),
            String(ideItem.exec_cmd)
        ])
    }

    function triggerDesktopMenuAction(itemData) {
        var act = itemData ? itemData.action : ""
        if (act === "toggle_ide_dropdown") {
            root.openIdeSubmenu()
            return
        }
        if (act === "open_ide") {
            root.launchIde(itemData.ideData)
            return
        }
        root.closeDesktopMenu()
        var shDir = root.homeDir + "/.hyprconf/hypr/scripts/sh"
        if (act === "wallpaper") Quickshell.execDetached([shDir + "/qs-wallpaper.sh"])
        else if (act === "overview") Quickshell.execDetached([shDir + "/qs-switcher.sh", "--overview"])
        else if (act === "files") Quickshell.execDetached(["sh", "-c", "dolphin || thunar"])
        else if (act === "browser") Quickshell.execDetached([shDir + "/browser.sh", "op"])
        else if (act === "screenshot") Quickshell.execDetached([shDir + "/qs-screenshot.sh"])
        else if (act === "display") Quickshell.execDetached([shDir + "/qs-settings.sh", "--display"])
        else if (act === "terminal") Quickshell.execDetached(["kitty"])
        else if (act === "updater") Quickshell.execDetached([shDir + "/qs-updater.sh"])
        else if (act === "settings") Quickshell.execDetached([shDir + "/qs-settings.sh"])
        else if (act === "reload") Quickshell.execDetached(["sh", "-c", 'hyprctl reload; exec "$1"', "_", shDir + "/qs-reload.sh"])
    }

    Loader {
        id: widgetsWinLoader
        active: root.hasAnyWidget || (root.layerActive && (!root.widgetsConfig || root.widgetsConfig.desktop_menu !== false))
        sourceComponent: Component {
            PanelWindow {
                id: win

                WlrLayershell.namespace: "hyprconf-widgets"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                anchors.top: true
                anchors.bottom: true
                anchors.left: true
                anchors.right: true
                color: "transparent"

                Item {
                    id: widgetsCanvas
                    anchors.fill: parent

                    // Desktop Right-Click Context Menu Trigger (only catches clicks reaching the empty wallpaper layer)
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton | Qt.LeftButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                root.openDesktopMenu(mouse.x, mouse.y)
                            } else {
                                root.closeDesktopMenu()
                            }
                        }
                    }

                    // 1. Clock Widget (lazy-loaded)
                    Loader {
                        readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.clock) ? root.widgetsConfig.widgets.clock : null
                        active: root.layerActive && Boolean(cfg && cfg.enabled !== false)
                        visible: active
                        sourceComponent: Component {
                            DesktopClock {
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.clock) ? root.widgetsConfig.widgets.clock : null
                                widgetConfig: cfg || ({})
                                scale: cfg && cfg.scale ? cfg.scale : 1.0
                                transformOrigin: Item.Center
                                x: cfg ? Math.round(cfg.x * win.width - width / 2) : 100
                                y: cfg ? Math.round(cfg.y * win.height - height / 2) : 100
                            }
                        }
                    }

                    // 2. Audio Visualizer Widget (lazy-loaded)
                    Loader {
                        readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.visualizer) ? root.widgetsConfig.widgets.visualizer : null
                        active: root.layerActive && Boolean(cfg && cfg.enabled !== false)
                        visible: active
                        sourceComponent: Component {
                            DesktopVisualizer {
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.visualizer) ? root.widgetsConfig.widgets.visualizer : null
                                widgetConfig: cfg || ({})
                                scale: cfg && cfg.scale ? cfg.scale : 1.0
                                transformOrigin: Item.Center
                                x: cfg ? Math.round(cfg.x * win.width - width / 2) : 100
                                y: cfg ? Math.round(cfg.y * win.height - height / 2) : 300
                            }
                        }
                    }

                    // 3. System Monitor Widget (lazy-loaded)
                    Loader {
                        readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.system_monitor) ? root.widgetsConfig.widgets.system_monitor : null
                        active: root.layerActive && Boolean(cfg && cfg.enabled !== false)
                        visible: active
                        sourceComponent: Component {
                            DesktopSystemMonitor {
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.system_monitor) ? root.widgetsConfig.widgets.system_monitor : null
                                widgetConfig: cfg || ({})
                                scale: cfg && cfg.scale ? cfg.scale : 1.0
                                transformOrigin: Item.Center
                                x: cfg ? Math.round(cfg.x * win.width - width / 2) : 500
                                y: cfg ? Math.round(cfg.y * win.height - height / 2) : 100
                            }
                        }
                    }

                    // 4. Audio Player Widget (lazy-loaded)
                    Loader {
                        readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.audio_player) ? root.widgetsConfig.widgets.audio_player : null
                        active: root.layerActive && Boolean(cfg && cfg.enabled !== false)
                        visible: active
                        sourceComponent: Component {
                            DesktopAudioPlayer {
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.audio_player) ? root.widgetsConfig.widgets.audio_player : null
                                widgetConfig: cfg || ({})
                                scale: cfg && cfg.scale ? cfg.scale : 1.0
                                transformOrigin: Item.Center
                                x: cfg ? Math.round(cfg.x * win.width - width / 2) : 100
                                y: cfg ? Math.round(cfg.y * win.height - height / 2) : 500
                            }
                        }
                    }

                    // 5. Weather Widget (lazy-loaded)
                    Loader {
                        readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.weather) ? root.widgetsConfig.widgets.weather : null
                        active: root.layerActive && Boolean(cfg && cfg.enabled !== false)
                        visible: active
                        sourceComponent: Component {
                            DesktopWeather {
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.weather) ? root.widgetsConfig.widgets.weather : null
                                widgetConfig: cfg || ({})
                                scale: cfg && cfg.scale ? cfg.scale : 1.0
                                transformOrigin: Item.Center
                                x: cfg ? Math.round(cfg.x * win.width - width / 2) : 100
                                y: cfg ? Math.round(cfg.y * win.height - height / 2) : 650
                            }
                        }
                    }
                }
            }
        }
    }

    // Dedicated Overlay Window for Desktop Right-Click Menu + Hover Submenu (ensures Esc & click-outside dismiss reliably)
    Loader {
        id: menuOverlayLoader
        active: root.desktopMenuOpen
        sourceComponent: Component {
            PanelWindow {
                id: menuWin

                WlrLayershell.namespace: "quickshell-desktop-menu"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.keyboardFocus: root.desktopMenuVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                anchors.top: true
                anchors.bottom: true
                anchors.left: true
                anchors.right: true
                color: "transparent"

                readonly property real mainMenuX: Math.max(12, Math.min(menuWin.width - desktopContextMenu.width - 12, root.menuX))
                readonly property real mainMenuY: Math.max(12, Math.min(menuWin.height - desktopContextMenu.height - 12, root.menuY))
                readonly property bool openSubmenuLeft: (mainMenuX + 216 + 6 + 196 + 12) > menuWin.width

                Shortcut {
                    sequence: "Escape"
                    enabled: root.desktopMenuOpen
                    onActivated: root.closeDesktopMenu()
                }

                Item {
                    id: menuOverlayCanvas
                    anchors.fill: parent

                    // Click outside to close (or right-click elsewhere to reposition cleanly)
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton | Qt.LeftButton
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                root.openDesktopMenu(mouse.x, mouse.y)
                            } else {
                                root.closeDesktopMenu()
                            }
                        }
                    }

                    Rectangle {
                        id: desktopContextMenu
                        x: menuWin.mainMenuX
                        y: menuWin.mainMenuY
                        z: 100
                        width: 216
                        height: menuCol.implicitHeight + 16
                        radius: 14
                        color: Theme.glassBase
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.28)
                        focus: true
                        property real openFraction: 0.0
                        property real fadeOpacity: 0.0
                        opacity: fadeOpacity
                        transform: [
                            Translate { y: -14 * (1.0 - desktopContextMenu.openFraction) },
                            Scale {
                                origin.x: desktopContextMenu.width / 2
                                origin.y: 0
                                xScale: 0.82 + 0.18 * desktopContextMenu.openFraction
                                yScale: 0.82 + 0.18 * desktopContextMenu.openFraction
                            }
                        ]
                        states: [
                            State {
                                name: "open"
                                when: root.desktopMenuVisible
                                PropertyChanges {
                                    target: desktopContextMenu
                                    openFraction: 1.0
                                    fadeOpacity: 1.0
                                }
                            }
                        ]
                        transitions: [
                            Transition {
                                to: "open"
                                ParallelAnimation {
                                    SpringAnimation {
                                        target: desktopContextMenu
                                        property: "openFraction"
                                        spring: 6.0
                                        damping: 0.26
                                        epsilon: 0.003
                                    }
                                    NumberAnimation {
                                        target: desktopContextMenu
                                        property: "fadeOpacity"
                                        duration: 160
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                                    }
                                }
                            },
                            Transition {
                                to: ""
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: desktopContextMenu
                                        property: "openFraction"
                                        duration: 150
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                                    }
                                    NumberAnimation {
                                        target: desktopContextMenu
                                        property: "fadeOpacity"
                                        duration: 135
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                                    }
                                }
                            }
                        ]
                        Component.onCompleted: desktopContextMenu.forceActiveFocus()
                        Keys.onEscapePressed: root.closeDesktopMenu()

                        ColumnLayout {
                            id: menuCol
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 2

                            Repeater {
                                model: root.desktopMenuActions
                                delegate: Item {
                                    id: menuItem
                                    required property var modelData
                                    readonly property bool isSep: Boolean(modelData.separator)
                                    readonly property bool isDropdown: Boolean(modelData.hasDropdown)
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: isSep ? 7 : 33

                                    onYChanged: if (isDropdown) root.ideRowOffsetY = y + 8
                                    Component.onCompleted: if (isDropdown) root.ideRowOffsetY = y + 8

                                    Rectangle {
                                        visible: menuItem.isSep
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 1
                                        color: Theme.alpha(Theme.foreground, 0.12)
                                    }

                                    Rectangle {
                                        visible: !menuItem.isSep
                                        anchors.fill: parent
                                        radius: 8
                                        color: (mMouse.containsMouse || (menuItem.isDropdown && root.ideSubmenuVisible))
                                            ? Theme.alpha(Theme.accent, 0.16)
                                            : "transparent"

                                        Behavior on color {
                                            ColorAnimation { duration: 110; easing.type: Easing.OutCubic }
                                        }

                                        HoverHandler {
                                            enabled: menuItem.isDropdown && root.desktopMenuVisible
                                            onHoveredChanged: {
                                                root.ideTriggerHovered = hovered
                                                if (hovered) {
                                                    root.openIdeSubmenu()
                                                } else {
                                                    ideCloseTimer.restart()
                                                }
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Image {
                                                Layout.preferredWidth: 16
                                                Layout.preferredHeight: 16
                                                sourceSize.width: 32
                                                sourceSize.height: 32
                                                fillMode: Image.PreserveAspectFit
                                                smooth: true
                                                asynchronous: true
                                                source: menuItem.modelData.icon || ""
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: menuItem.modelData.label || ""
                                                font.family: "Outfit"
                                                font.pixelSize: 13
                                                font.weight: (mMouse.containsMouse || (menuItem.isDropdown && root.ideSubmenuVisible)) ? Font.DemiBold : Font.Medium
                                                color: (mMouse.containsMouse || (menuItem.isDropdown && root.ideSubmenuVisible)) ? Theme.accent : Theme.foreground
                                            }

                                            Image {
                                                visible: menuItem.isDropdown
                                                Layout.preferredWidth: 13
                                                Layout.preferredHeight: 13
                                                sourceSize.width: 26
                                                sourceSize.height: 26
                                                smooth: true
                                                source: root.chevronSvg
                                                rotation: menuWin.openSubmenuLeft ? 180 : 0
                                            }
                                        }

                                        MouseArea {
                                            id: mMouse
                                            anchors.fill: parent
                                            enabled: !menuItem.isSep && root.desktopMenuVisible
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: {
                                                if (!menuItem.isDropdown && (root.ideDropdownOpen || root.ideSubmenuVisible)) {
                                                    root.ideTriggerHovered = false
                                                    root.closeIdeSubmenu()
                                                }
                                            }
                                            onClicked: root.triggerDesktopMenuAction(menuItem.modelData)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Cascading IDE Hover Submenu (opens left or right depending on screen room)
                    Loader {
                        id: ideSubmenuLoader
                        active: root.desktopMenuOpen && root.ideDropdownOpen && root.installedIdes && root.installedIdes.length > 1
                        z: 101
                        readonly property real subWidth: 196
                        x: menuWin.openSubmenuLeft
                            ? Math.max(12, menuWin.mainMenuX - subWidth - 6)
                            : Math.min(menuWin.width - subWidth - 12, menuWin.mainMenuX + 216 + 6)
                        y: Math.max(12, Math.min(menuWin.height - (item ? item.height : 160) - 12, menuWin.mainMenuY + root.ideRowOffsetY - 6))
                        sourceComponent: Component {
                            Rectangle {
                                id: ideSubmenu
                                width: ideSubmenuLoader.subWidth
                                height: ideSubCol.implicitHeight + 12
                                radius: 14
                                color: Theme.glassBase
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.28)
                                property real openFraction: 0.0
                                property real fadeOpacity: 0.0
                                opacity: fadeOpacity
                                transform: [
                                    Translate { x: (menuWin.openSubmenuLeft ? 14 : -14) * (1.0 - ideSubmenu.openFraction) },
                                    Scale {
                                        origin.x: menuWin.openSubmenuLeft ? ideSubmenu.width : 0
                                        origin.y: 16
                                        xScale: 0.82 + 0.18 * ideSubmenu.openFraction
                                        yScale: 0.82 + 0.18 * ideSubmenu.openFraction
                                    }
                                ]
                                states: [
                                    State {
                                        name: "open"
                                        when: root.ideSubmenuVisible
                                        PropertyChanges {
                                            target: ideSubmenu
                                            openFraction: 1.0
                                            fadeOpacity: 1.0
                                        }
                                    }
                                ]
                                transitions: [
                                    Transition {
                                        to: "open"
                                        ParallelAnimation {
                                            SpringAnimation {
                                                target: ideSubmenu
                                                property: "openFraction"
                                                spring: 6.0
                                                damping: 0.26
                                                epsilon: 0.003
                                            }
                                            NumberAnimation {
                                                target: ideSubmenu
                                                property: "fadeOpacity"
                                                duration: 160
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                                            }
                                        }
                                    },
                                    Transition {
                                        to: ""
                                        ParallelAnimation {
                                            NumberAnimation {
                                                target: ideSubmenu
                                                property: "openFraction"
                                                duration: 150
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                                            }
                                            NumberAnimation {
                                                target: ideSubmenu
                                                property: "fadeOpacity"
                                                duration: 135
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                                            }
                                        }
                                    }
                                ]

                                HoverHandler {
                                    enabled: root.desktopMenuVisible
                                    onHoveredChanged: {
                                        root.ideSubmenuHovered = hovered
                                        if (hovered) {
                                            ideCloseTimer.stop()
                                        } else {
                                            ideCloseTimer.restart()
                                        }
                                    }
                                }

                                ColumnLayout {
                                    id: ideSubCol
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: 2

                                    Repeater {
                                        model: root.installedIdes
                                        delegate: Rectangle {
                                            id: ideRow
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 33
                                            radius: 8
                                            color: ideMouse.containsMouse ? Theme.alpha(Theme.accent, 0.16) : "transparent"

                                            Behavior on color {
                                                ColorAnimation { duration: 110; easing.type: Easing.OutCubic }
                                            }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                spacing: 10

                                                Image {
                                                    Layout.preferredWidth: 16
                                                    Layout.preferredHeight: 16
                                                    sourceSize.width: 32
                                                    sourceSize.height: 32
                                                    fillMode: Image.PreserveAspectFit
                                                    smooth: true
                                                    asynchronous: true
                                                    source: (ideRow.modelData.icon_path && ideRow.modelData.icon_path.length > 0)
                                                        ? ideRow.modelData.icon_path
                                                        : root.codeIconSvg
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: ideRow.modelData.name || ""
                                                    elide: Text.ElideRight
                                                    font.family: "Outfit"
                                                    font.pixelSize: 13
                                                    font.weight: ideMouse.containsMouse ? Font.DemiBold : Font.Medium
                                                    color: ideMouse.containsMouse ? Theme.accent : Theme.foreground
                                                }
                                            }

                                            MouseArea {
                                                id: ideMouse
                                                anchors.fill: parent
                                                enabled: root.ideSubmenuVisible && root.desktopMenuVisible
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.launchIde(ideRow.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
