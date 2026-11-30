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
    property real menuX: 0
    property real menuY: 0

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property var desktopMenuActions: [
        { label: "Change Wallpaper", sub: "Wallpapers & FX", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="3"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="M21 15l-5-5L5 21"/></svg>'), action: "wallpaper" },
        { label: "Window Overview", sub: "Switch & Organize", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="8" height="8" rx="1.5"/><rect x="13" y="3" width="8" height="8" rx="1.5"/><rect x="3" y="13" width="8" height="8" rx="1.5"/><rect x="13" y="13" width="8" height="8" rx="1.5"/></svg>'), action: "overview" },
        { label: "Screenshot & Record", sub: "Capture Screen", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 8h3l2-3h6l2 3h3v11H4z"/><circle cx="12" cy="13" r="3.5"/></svg>'), action: "screenshot" },
        { label: "Display & Orientation", sub: "Rotation & Layout", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>'), action: "display" },
        { label: root.layerActive ? "Hide Desktop Widgets" : "Show Desktop Widgets", sub: "Toggle Overlay", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><polyline points="12 7 12 12 15 14"/></svg>'), action: "toggle_widgets" },
        { label: "Open Terminal", sub: "Launch Kitty", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/></svg>'), action: "terminal" },
        { label: "Settings Studio", sub: "Customize Desktop", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>'), action: "settings" },
        { label: "Reload Desktop Shell", sub: "Refresh Hyprconf", icon: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M2.5 22v-6h6M2 11.5a10 10 0 0 1 18.8-4.3M22 12.5a10 10 0 0 1-18.8 4.2"/></svg>'), action: "reload" }
    ]

    function triggerDesktopMenuAction(act) {
        root.desktopMenuOpen = false
        var shDir = root.homeDir + "/.hyprconf/hypr/scripts/sh"
        if (act === "wallpaper") Quickshell.execDetached([shDir + "/qs-wallpaper.sh"])
        else if (act === "overview") Quickshell.execDetached([shDir + "/qs-switcher.sh", "--overview"])
        else if (act === "screenshot") Quickshell.execDetached([shDir + "/qs-screenshot.sh"])
        else if (act === "display") Quickshell.execDetached([shDir + "/qs-settings.sh", "--display"])
        else if (act === "toggle_widgets") {
            if (root.widgetsConfig) {
                var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                copy.enabled = !copy.enabled
                root.widgetsConfig = copy
                root.persistWidgetsConfig(copy)
            }
        }
        else if (act === "terminal") Quickshell.execDetached(["kitty"])
        else if (act === "settings") Quickshell.execDetached([shDir + "/qs-settings.sh"])
        else if (act === "reload") Quickshell.execDetached([shDir + "/qs-reload.sh"])
    }

    Loader {
        id: widgetsWinLoader
        active: root.hasAnyWidget || root.desktopMenuOpen || (root.layerActive && (!root.widgetsConfig || root.widgetsConfig.desktop_menu !== false))
        sourceComponent: Component {
            PanelWindow {
                id: win

                WlrLayershell.namespace: "hyprconf-widgets"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.keyboardFocus: root.desktopMenuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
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
                                root.menuX = Math.max(12, Math.min(win.width - 252, mouse.x))
                                root.menuY = Math.max(12, Math.min(win.height - 340, mouse.y))
                                root.desktopMenuOpen = true
                            } else {
                                root.desktopMenuOpen = false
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

                    // Floating Obsidian Desktop Right-Click Context Menu (Lazy-loaded on open)
                    Loader {
                        id: desktopMenuLoader
                        active: root.desktopMenuOpen
                        z: 100
                        x: root.menuX
                        y: root.menuY
                        sourceComponent: Component {
                            Rectangle {
                                id: desktopContextMenu
                                width: 240
                                height: menuCol.implicitHeight + 16
                                radius: 16
                                color: Theme.glassBase
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.28)
                                focus: true
                                Keys.onEscapePressed: root.desktopMenuOpen = false

                                ColumnLayout {
                                    id: menuCol
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 3

                                    Repeater {
                                        model: root.desktopMenuActions
                                        delegate: Rectangle {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 36
                                            radius: 9
                                            color: mMouse.containsMouse ? Theme.alpha(Theme.accent, 0.16) : "transparent"

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                spacing: 10

                                                Image {
                                                    Layout.preferredWidth: 16
                                                    Layout.preferredHeight: 16
                                                    source: modelData.icon
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: modelData.label
                                                    font.family: "Outfit"
                                                    font.pixelSize: 12
                                                    font.weight: mMouse.containsMouse ? Font.DemiBold : Font.Medium
                                                    color: mMouse.containsMouse ? Theme.accent : Theme.foreground
                                                }

                                                Text {
                                                    text: modelData.sub
                                                    font.family: "Outfit"
                                                    font.pixelSize: 10
                                                    color: Theme.muted
                                                }
                                            }

                                            MouseArea {
                                                id: mMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.triggerDesktopMenuAction(modelData.action)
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
