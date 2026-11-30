//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "."
import "./effects_mod" as Effects

FloatingWindow {
    id: window
    title: "Hyprland & Quickshell Settings"
    implicitWidth: 1220
    implicitHeight: 800
    color: "transparent"
    onClosed: Qt.quit()

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    readonly property string configPath: homeDir + "/.local/share/hyprconf/lockscreen.json"
    readonly property string fallbackConfigPath: homeDir + "/.hyprconf/quickshell/lockscreen.json"
    property real avatarTimestamp: 1
    readonly property string avatarPath: "file://" + homeDir + "/.hyprconf/hypr/.cache/.face" + (avatarTimestamp > 1 ? ("?t=" + avatarTimestamp) : "")
    property real wallpaperTimestamp: Date.now()
    readonly property string wallpaperPath: "file://" + homeDir + "/.hyprconf/hypr/.cache/current_wallpaper.png?t=" + wallpaperTimestamp
    readonly property alias toastTimer: toastTimer

    IpcHandler {
        target: "settings"
        function openHyprconf() {
            window.activeRootNav = 0
            window.activeSection = 0
            window.visible = true
        }
        function openAppearance() {
            window.activeRootNav = 0
            window.activeSection = 1
            window.visible = true
        }
        function openDisplay() {
            window.activeRootNav = 0
            window.activeSection = 2
            window.visible = true
        }
        function openIsland() {
            window.activeRootNav = 1
            window.activeSection = 10
            window.visible = true
        }
        function openControlCenterCustomizer() {
            window.activeRootNav = 1
            window.activeSection = 10
            if (typeof islandSection !== "undefined" && islandSection) {
                islandSection.activeTab = 1
            }
            window.visible = true
        }
        function openWidgets() {
            window.activeRootNav = 2
            window.activeSection = 11
            window.visible = true
        }
        function openWidgetsLibrary() {
            window.activeRootNav = 2
            window.activeSection = 11
            if (typeof widgetsSection !== "undefined" && widgetsSection) widgetsSection.activeTab = 0
            window.visible = true
        }
        function openWidgetsCustomizer() {
            window.activeRootNav = 2
            window.activeSection = 11
            if (typeof widgetsSection !== "undefined" && widgetsSection) widgetsSection.activeTab = 1
            window.visible = true
        }
        function openWeatherCustomizer() {
            window.activeRootNav = 2
            window.activeSection = 11
            if (typeof widgetsSection !== "undefined" && widgetsSection) {
                widgetsSection.selectedWidgetId = "weather"
                widgetsSection.activeTab = 1
            }
            window.visible = true
        }
        function openVisualizerCustomizer() {
            window.activeRootNav = 2
            window.activeSection = 11
            if (typeof widgetsSection !== "undefined" && widgetsSection) {
                widgetsSection.selectedWidgetId = "visualizer"
                widgetsSection.activeTab = 1
            }
            window.visible = true
        }
        function openWidgetsGlobal() {
            window.activeRootNav = 2
            window.activeSection = 11
            if (typeof widgetsSection !== "undefined" && widgetsSection) widgetsSection.activeTab = 2
            window.visible = true
        }
        function openWeather() {
            window.activeRootNav = 3
            window.activeSection = 7
            window.visible = true
        }
        function openLockscreen() {
            window.activeRootNav = 4
            window.activeSection = 9
            if (typeof lockscreenSection !== "undefined" && lockscreenSection) {
                lockscreenSection.studioMode = 0
            }
            window.visible = true
        }
        function openLockscreenPreview() {
            window.activeRootNav = 4
            window.activeSection = 9
            if (typeof lockscreenSection !== "undefined" && lockscreenSection) {
                lockscreenSection.studioMode = 1
            }
            window.visible = true
        }
        function openLockscreenSettings(catIdx: int) {
            window.activeRootNav = 4
            window.activeSection = 9
            if (typeof lockscreenSection !== "undefined" && lockscreenSection) {
                lockscreenSection.studioMode = 2
                if (catIdx !== undefined && catIdx >= 0) {
                    lockscreenSection.controlCategoryTab = catIdx
                }
            }
            window.visible = true
        }
        function openDock() {
            window.activeRootNav = 5
            window.activeSection = 12
            window.visible = true
        }
        function openBar() {
            window.activeRootNav = 6
            window.activeSection = 14
            window.visible = true
        }
        function openKeybinds() {
            window.activeRootNav = 0
            window.activeSection = 6
            window.visible = true
        }
        function openUpdates() {
            window.activeRootNav = 7
            window.activeSection = 15
            window.visible = true
        }
        function openPlugins() {
            window.activeRootNav = 8
            window.activeSection = 16
            window.visible = true
        }
        function openPluginDetail(id: string) {
            window.activeRootNav = 8
            window.activeSection = 16
            window.visible = true
            if (typeof pluginsSection !== "undefined" && pluginsSection) {
                pluginsSection.openPluginDetailById(id)
            }
        }
        function openFastfetch() {
            window.activeRootNav = 9
            window.activeSection = 17
            window.visible = true
        }
    }

    // Default configuration template for Lockscreen
    function getDefaultConfig() {
        return {
            layout: {
                mode: "freeform",
                alignment: "center",
                vertical_offset: 0,
                module_spacing: 20,
                corner_power_buttons: false,
                corner_session_badge: false
            },
            positions: {
                clock: { x: 0.50, y: 0.18, scale: 1.0, preset: "top-center" },
                quote: { x: 0.50, y: 0.20, scale: 1.0, preset: "top-center" },
                user_avatar: { x: 0.50, y: 0.38, scale: 1.0, preset: "center" },
                username: { x: 0.50, y: 0.49, scale: 1.0, preset: "center" },
                session_lock: { x: 0.50, y: 0.53, scale: 1.0, preset: "center" },
                input_field: { x: 0.50, y: 0.60, scale: 1.0, preset: "center" },
                avatar: { x: 0.50, y: 0.52, scale: 1.0, preset: "center" },
                audio_visualizer: { x: 0.50, y: 0.72, scale: 1.0, preset: "bottom-center" },
                weather: { x: 0.50, y: 0.84, scale: 1.0, preset: "custom" },
                media_player: { x: 0.25, y: 0.88, scale: 1.0, preset: "bottom-left" },
                system_stats: { x: 0.50, y: 0.92, scale: 1.0, preset: "bottom-center" },
                power_controls: { x: 0.91, y: 0.07, scale: 1.0, preset: "top-right" },
                status_pill: { x: 0.14, y: 0.92, scale: 1.0, preset: "bottom-left" }
            },
            clock: {
                enabled: true,
                format_24h: false,
                show_am_pm: true,
                size: 84,
                weight: "Light"
            },
            date: {
                enabled: true,
                format: "long"
            },
            avatar: {
                enabled: true,
                theme: "celestial",
                size: 116,
                breathing_enabled: true,
                orbit_satellites_enabled: true,
                glow_enabled: true,
                show_username: true,
                show_status: true
            },
            modules: {
                user_avatar: true,
                username: true,
                session_lock: true,
                input_field: true,
                audio_visualizer: true,
                media_player: false,
                media_always_show: false,
                custom_quote: false,
                quote_text: "Crafting the digital realm.",
                system_stats: true,
                weather_widget: true,
                weather_city: "",
                weather_country: "",
                power_controls: false,
                status_pill: false
            },
            media_player_style: {
                layout: "controller",
                show_album_art: true,
                show_controls: true,
                show_when_paused: true
            },
            power_controls_style: {
                layout: "pill",
                safety_confirm: true,
                show_labels: false
            },
            status_pill_style: {
                show_battery: true,
                show_network: true,
                show_uptime: false
            },
            stats: {
                show_uptime: true,
                show_ram: true,
                show_cpu: true,
                show_disk: false,
                show_battery: true,
                unit_format: "percent",
                separator: "•"
            },
            backdrop: {
                blur: 0.0,
                vignette: 0.0,
                dimming: 0.0
            }
        }
    }

    // activeRootNav: 0 for "Hyprconf Settings", 1 for "Dynamic Island", 2 for "Desktop Widgets", 3 for "Weather", 4 for "Lockscreen Canvas", 5 for "Application Dock", 6 for "Top Bar Studio", 7 for "Updates & Releases", 8 for "Plugins", 9 for "Fastfetch Studio"
    property int activeRootNav: (Quickshell.env("QS_SETTINGS_SECTION") === "fastfetch" ? 9 : (Quickshell.env("QS_SETTINGS_SECTION") === "plugins" ? 8 : (Quickshell.env("QS_SETTINGS_SECTION") === "updates" ? 7 : (Quickshell.env("QS_SETTINGS_SECTION") === "keybinds" ? 0 : (Quickshell.env("QS_SETTINGS_SECTION") === "display" ? 0 : (Quickshell.env("QS_SETTINGS_SECTION") === "bar" ? 6 : (Quickshell.env("QS_SETTINGS_SECTION") === "island" ? 1 : (Quickshell.env("QS_SETTINGS_SECTION") === "widgets" ? 2 : (Quickshell.env("QS_SETTINGS_SECTION") === "dock" ? 5 : (Quickshell.env("QS_SETTINGS_SECTION") === "weather" ? 3 : (Quickshell.env("QS_SETTINGS_SECTION") === "lockscreen" ? 4 : 0)))))))))))
    // Sub-sections under Hyprconf Settings:
    // 0: Overview, 1: Appearance, 2: Display, 3: Animations, 4: Input, 5: Login Avatar, 6: Keybinds
    property int activeSection: (Quickshell.env("QS_SETTINGS_SECTION") === "fastfetch" ? 17 : (Quickshell.env("QS_SETTINGS_SECTION") === "plugins" ? 16 : (Quickshell.env("QS_SETTINGS_SECTION") === "updates" ? 15 : (Quickshell.env("QS_SETTINGS_SECTION") === "keybinds" ? 6 : (Quickshell.env("QS_SETTINGS_SECTION") === "display" ? 2 : (Quickshell.env("QS_SETTINGS_SECTION") === "bar" ? 14 : (Quickshell.env("QS_SETTINGS_SECTION") === "island" ? 10 : (Quickshell.env("QS_SETTINGS_SECTION") === "widgets" ? 11 : (Quickshell.env("QS_SETTINGS_SECTION") === "dock" ? 12 : (Quickshell.env("QS_SETTINGS_SECTION") === "weather" ? 7 : (Quickshell.env("QS_SETTINGS_SECTION") === "lockscreen" ? 9 : 0)))))))))))
    property int activeTab: 0 // Subtab in Lockscreen (0: Layout, 1: Clock, 2: Avatar, 3: Widgets, 4: Backdrop)
    property bool isDirty: false
    property bool lockscreenLoaded: false
    property bool lockscreenDirty: false
    property bool showSaveToast: false
    property string toastMessage: "Settings Saved"
    property var liveIdle: ({ lock_timeout: 0, dpms_timeout: 300, suspend_timeout: 1800, ignore_dbus_inhibit: false })
    property var liveDefaultApps: []
    property var liveStartupApps: []

    // Section sub-application lazy accessors
    readonly property var islandSection: (typeof islandSectionLoader !== "undefined") ? islandSectionLoader.item : null
    readonly property var widgetsSection: (typeof widgetsSectionLoader !== "undefined") ? widgetsSectionLoader.item : null
    readonly property var weatherSection: (typeof weatherSectionLoader !== "undefined") ? weatherSectionLoader.item : null
    readonly property var lockscreenSection: (typeof lockscreenSectionLoader !== "undefined") ? lockscreenSectionLoader.item : null
    readonly property var dockSection: (typeof dockSectionLoader !== "undefined") ? dockSectionLoader.item : null
    readonly property var barSection: (typeof barSectionLoader !== "undefined") ? barSectionLoader.item : null
    readonly property var updateSection: (typeof updateSectionLoader !== "undefined") ? updateSectionLoader.item : null
    readonly property var pluginsSection: (typeof pluginsSectionLoader !== "undefined") ? pluginsSectionLoader.item : null
    readonly property var keybindsSection: (typeof keybindsSectionLoader !== "undefined") ? keybindsSectionLoader.item : null

    onActiveRootNavChanged: {
        if (window.activeRootNav === 4 && !window.lockscreenDirty && !loadProc.running) {
            loadProc.running = true
        }
    }
    Component.onCompleted: {
        if (!loadProc.running) {
            loadProc.running = true
        }
    }

    // Bezier Curve Inspector & Easing Runner
    property string animInspectorCurve: "elegant_bounce"
    property real animInspectorP1x: 0.40
    property real animInspectorP1y: 1.07
    property real animInspectorP2x: 0.28
    property real animInspectorP2y: 1.15
    property real runnerTime: 0.0
    property bool runnerLoop: true
    property int runnerDurationMs: 1600

    SequentialAnimation {
        id: runnerAnimation
        loops: window.runnerLoop ? Animation.Infinite : 1
        running: window.runnerLoop

        NumberAnimation {
            target: window
            property: "runnerTime"
            from: 0.0
            to: 1.0
            duration: window.runnerDurationMs
            easing.type: Easing.Linear
        }

        PauseAnimation {
            duration: 650
        }

        ScriptAction {
            script: window.runnerTime = 0.0
        }
    }

    function evalBezier(t, x1, y1, x2, y2) {
        if (t <= 0) return 0.0
        if (t >= 1) return 1.0
        var s = t
        for (var i = 0; i < 8; i++) {
            var inv = 1.0 - s
            var x = 3.0 * inv * inv * s * x1 + 3.0 * inv * s * s * x2 + s * s * s
            var dx = 3.0 * inv * inv * x1 + 6.0 * inv * s * (x2 - x1) + 3.0 * s * s * (1.0 - x2)
            if (Math.abs(dx) < 1e-6) break
            s -= (x - t) / dx
            s = Math.max(0.0, Math.min(1.0, s))
        }
        var inv = 1.0 - s
        return 3.0 * inv * inv * s * y1 + 3.0 * inv * s * s * y2 + s * s * s
    }

    function selectBezierPreset(name) {
        window.animInspectorCurve = name
        if (window.liveCurves && window.liveCurves[name]) {
            var pts = window.liveCurves[name]
            if (pts.length >= 2) {
                window.animInspectorP1x = pts[0][0]
                window.animInspectorP1y = pts[0][1]
                window.animInspectorP2x = pts[1][0]
                window.animInspectorP2y = pts[1][1]
            }
        }
    }

    function saveCurrentCurve() {
        var cPending = window.pendingHyprChanges.curve || ({})
        cPending[window.animInspectorCurve] = [
            [Number(window.animInspectorP1x.toFixed(2)), Number(window.animInspectorP1y.toFixed(2))],
            [Number(window.animInspectorP2x.toFixed(2)), Number(window.animInspectorP2y.toFixed(2))]
        ]
        window.markHypr("curve", cPending)
    }

    function createCustomCurve(name) {
        var clean = name.trim().toLowerCase().replace(/[^a-z0-9_]/g, '_')
        if (!clean) return false
        var updated = Object.assign({}, window.liveCurves)
        updated[clean] = [
            [Number(window.animInspectorP1x.toFixed(2)), Number(window.animInspectorP1y.toFixed(2))],
            [Number(window.animInspectorP2x.toFixed(2)), Number(window.animInspectorP2y.toFixed(2))]
        ]
        window.liveCurves = updated
        window.animInspectorCurve = clean
        window.saveCurrentCurve()
        window.toastMessage = "Custom curve '" + clean + "' created & queued!"
        window.showSaveToast = true
        toastTimer.restart()
        return true
    }

    function deleteCustomCurve(name) {
        if (!name) return
        var updated = Object.assign({}, window.liveCurves)
        delete updated[name]
        window.liveCurves = updated

        var dPending = window.pendingHyprChanges.delete_curve || []
        if (dPending.indexOf(name) === -1) {
            dPending.push(name)
        }
        window.markHypr("delete_curve", dPending)

        var cPending = window.pendingHyprChanges.curve || ({})
        delete cPending[name]
        window.markHypr("curve", cPending)

        var remaining = Object.keys(window.liveCurves)
        if (remaining.length > 0) {
            window.selectBezierPreset(remaining[0])
            if (typeof runnerAnimation !== "undefined" && runnerAnimation) {
                runnerAnimation.restart()
            }
        }
        window.toastMessage = "Curve '" + name + "' removed"
        window.showSaveToast = true
        toastTimer.restart()
    }

    function updateAnimLeafPending(leaf, speed, bezier, style, enabled) {
        var lPending = window.pendingHyprChanges.anim_leaf || ({})
        lPending[leaf] = {
            "speed": Number(speed),
            "bezier": bezier,
            "style": (style !== undefined) ? style : "",
            "enabled": (enabled !== undefined) ? enabled : true
        }
        window.markHypr("anim_leaf", lPending)
    }

    function updateMonitorPending(output, mode, scale, pos, transform, mirror) {
        var mPending = window.pendingHyprChanges.monitor || ({})
        var existing = mPending[output] || ({})
        var baseItem = null
        for (var i = 0; i < (window.liveMonitors ? window.liveMonitors.length : 0); i++) {
            if (window.liveMonitors[i].output === output) {
                baseItem = window.liveMonitors[i]
                break
            }
        }
        var nextMode = (mode !== undefined && mode !== null) ? mode : (existing.mode !== undefined ? existing.mode : (baseItem ? baseItem.mode : "preferred"))
        var nextScale = (scale !== undefined && scale !== null) ? scale : (existing.scale !== undefined ? existing.scale : (baseItem ? baseItem.scale : 1.0))
        var nextPos = (pos !== undefined && pos !== null) ? pos : (existing.position !== undefined ? existing.position : (baseItem ? baseItem.position : "auto"))
        var nextTr = (transform !== undefined && transform !== null) ? transform : (existing.transform !== undefined ? existing.transform : (baseItem && baseItem.transform !== undefined ? baseItem.transform : 0))
        var nextMir = (mirror !== undefined && mirror !== null) ? mirror : (existing.mirror !== undefined ? existing.mirror : (baseItem && baseItem.mirror ? baseItem.mirror : ""))
        mPending[output] = {
            "mode": nextMode,
            "scale": nextScale,
            "position": nextPos || "auto",
            "transform": nextTr,
            "mirror": nextMir || ""
        }
        window.markHypr("monitor", mPending)
    }

    function monitorLogicalDims(monItem) {
        if (!monItem) return { w: 1920, h: 1080 }
        var mStr = String(monItem.mode || "1920x1080@60.0").split("@")[0]
        var parts = mStr.split("x")
        var w = parseInt(parts[0], 10) || 1920
        var h = parseInt(parts[1], 10) || 1080
        var sc = (typeof monItem.scale === "number" && monItem.scale > 0.1) ? monItem.scale : 1.0
        var tr = parseInt(monItem.transform || 0, 10)
        if (tr % 2 === 1) {
            var tmp = w; w = h; h = tmp
        }
        return { w: Math.round(w / sc), h: Math.round(h / sc) }
    }

    function monitorCoords(monItem, fallbackX) {
        var posStr = String((monItem && monItem.position) ? monItem.position : "auto")
        var m = posStr.match(/^(-?\d+)x(-?\d+)$/)
        if (m) return { x: parseInt(m[1], 10), y: parseInt(m[2], 10) }
        return { x: fallbackX || 0, y: 0 }
    }

    function arrangeMonitorsPreset(preset) {
        var mons = []
        var src = window.liveMonitors || []
        for (var i = 0; i < src.length; i++) {
            if (src[i].output !== "") mons.push(src[i])
        }
        if (mons.length === 0) return
        var curX = 0
        var curY = 0
        for (var j = 0; j < mons.length; j++) {
            var mon = mons[j]
            var dims = window.monitorLogicalDims(mon)
            var nextPos = "0x0"
            if (preset === "auto") {
                nextPos = "auto"
            } else if (preset === "horizontal") {
                nextPos = curX + "x0"
                curX += dims.w
            } else if (preset === "vertical") {
                nextPos = "0x" + curY
                curY += dims.h
            } else if (preset === "left") {
                nextPos = (j === 0 ? "0x0" : (-dims.w) + "x0")
            }
            mon.position = nextPos
            window.updateMonitorPending(mon.output, mon.mode, mon.scale, nextPos, mon.transform, mon.mirror)
        }
        window.liveMonitors = window.liveMonitors.slice()
    }

    function updateInputBoolPending(key, val) {
        window.liveInput[key] = val
        var bPending = window.pendingHyprChanges.input_bool || ({})
        bPending[key] = val
        window.markHypr("input_bool", bPending)
    }

    function getStyleOptionsForLeaf(leaf) {
        if (leaf === "windowsIn" || leaf === "windowsOut" || leaf === "windowsMove") {
            return ["slide", "slide down", "slide up", "slide left", "slide right", "popin 80%", "popin 50%", "fade"]
        }
        if (leaf === "workspaces" || leaf === "specialWorkspace") {
            return ["slidevert", "slide", "slidefade", "slidefadevert 15%"]
        }
        if (leaf === "layersIn" || leaf === "layersOut") {
            return ["slide", "popin", "fade"]
        }
        if (leaf === "border" || leaf === "borderangle") {
            return ["loop", "once"]
        }
        return ["default", "fade"]
    }

    function getLeafMeta(leaf) {
        if (leaf === "windowsIn") return { title: "Windows Open", badge: "Window", icon: 1 }
        if (leaf === "windowsOut") return { title: "Windows Close", badge: "Window", icon: 1 }
        if (leaf === "windowsMove") return { title: "Windows Move", badge: "Move/Resize", icon: 1 }
        if (leaf === "workspaces") return { title: "Workspaces", badge: "Workspace", icon: 2 }
        if (leaf === "specialWorkspace") return { title: "Special Workspace", badge: "Scratchpad", icon: 2 }
        if (leaf === "layersIn") return { title: "Layers Entrance", badge: "Layers / UI", icon: 0 }
        if (leaf === "layersOut") return { title: "Layers Exit", badge: "Layers / UI", icon: 0 }
        if (leaf === "fade") return { title: "Opacity Fade", badge: "Fade", icon: 1 }
        if (leaf === "fadeIn") return { title: "Fade Entrance", badge: "Fade", icon: 1 }
        if (leaf === "fadeOut") return { title: "Fade Exit", badge: "Fade", icon: 1 }
        if (leaf === "border") return { title: "Active Border", badge: "Border", icon: 1 }
        if (leaf === "borderangle") return { title: "Border Angle", badge: "Gradient", icon: 1 }
        return { title: leaf, badge: "Animation", icon: 3 }
    }

    // Lockscreen Config
    property var config: getDefaultConfig()

    // Hyprland Backend State
    property var backendData: null
    property var pendingHyprChanges: ({})
    property var liveAppearance: ({
        border: 2,
        dual_tone_border: true,
        sketch_transition: true,
        rounding: 16,
        inner_gap: 4,
        outer_gap: 10,
        blur_size: 4,
        blur_pass: 4,
        opacity_act: 0.95,
        opacity_deact: 0.90,
        shadow_range: 0,
        layout: "scrolling",
        column_width: 0.8,
        glow_enabled: false,
        glow_range: 15,
        glow_render_power: 2,
        blur_enabled: true,
        blur_passes: 1,
        blur_ignore_opacity: true,
        blur_new_optimizations: true,
        blur_xray: false,
        blur_noise: 0.0117,
        blur_contrast: 0.8916,
        blur_brightness: 1.0,
        blur_vibrancy: 0.1696,
        blur_vibrancy_darkness: 0.0,
        blur_special: false,
        blur_popups: false,
        blur_popups_ignorealpha: 0.2,
        blur_input_methods: false,
        blur_input_methods_ignorealpha: 0.2,
        blur_proportional: false,
        blur_variant: "kawase",
        blur_acrylic_aberration: 0.025,
        blur_acrylic_bulb: 48.0,
        blur_acrylic_clarity: 0.82,
        blur_acrylic_refraction: 24.0,
        blur_aurora_intensity: 0.35,
        blur_aurora_speed: 1.0,
        blur_drops_speed: 3.0,
        blur_fluid_jar_distortion: 8.0,
        blur_fluid_jar_fill_amount: 0.5,
        blur_fluid_jar_mass: 1.4,
        blur_fluid_jar_precision: 2.0,
        blur_fluid_jar_speed: 3.7,
        blur_fluid_jar_turbulence: 1.2,
        blur_glass_refraction: 20.0,
        blur_glass_roughness: 1.0,
        blur_glass_size: 40.0,
        blur_haze_intensity: 0.35,
        blur_haze_iridescence: 0.7,
        blur_heat_shimmer_speed: 1.0,
        blur_ripple_duration: 0.45,
        blur_ripple_radius: 400.0,
        blur_ripple_strength: 30.0,
        blur_ripple_width: 32.0,
        blur_water_damping: 0.95,
        blur_water_duration: 12.0,
        blur_water_radius: 20.0,
        blur_water_speed: 0.76,
        blur_water_strength: 32.0,
        motion_blur_enabled: true,
        motion_blur_samples: 10,
        wobble_enabled: true,
        wobble_mesh: 14,
        wobble_stiffness: 225,
        wobble_damping: 14,
        wobble_mass: 1.0,
        wobble_intensity: 0.15,
        wobble_value_epsilon: 0.15,
        wobble_velocity_epsilon: 1.2
    })
    property var liveInput: ({
        sensitivity: 0.0,
        natural_scroll: true,
        tap_to_click: true,
        disable_while_typing: true,
        left_handed: false,
        numlock_by_default: true
    })
    property var liveMonitors: []
    property var liveAnimations: []
    property var liveCurves: ({})
    property bool liveAnimGlobal: true
    property var liveEnvVars: []
    property var liveKeybinds: []
    property var liveFiles: []
    property var liveAvatar: ({})
    property var liveSddm: ({ current_theme: "prohori", is_silent_sddm: false, silent_sddm_available: true })
    property bool showNewCurveCreator: false

    // Search queries
    property string keybindSearchQuery: ""
    property string envSearchQuery: ""

    // Real-time typed properties
    property string liveWeatherCity: ""
    property string liveWeatherCountry: ""
    property string liveQuoteText: "Crafting the digital realm."
    property var sysStatsData: null
    property var currentTime: new Date()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: window.currentTime = new Date()
    }

    // ── System Stats Poller ──────────────────────────────────────────────────
    Process {
        id: sysStatsProc
        command: ["python3", window.homeDir + "/.hyprconf/hypr/scripts/py/system-stats.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        window.sysStatsData = JSON.parse(text.trim())
                    } catch(e) {}
                }
            }
        }
    }

    Timer {
        interval: 2500
        repeat: true
        running: window.visible && (window.activeRootNav === 0 || window.activeRootNav === 2 || window.activeRootNav === 4)
        onTriggered: {
            if (!sysStatsProc.running) {
                sysStatsProc.running = true
            }
        }
    }

    // ── Backend Get Process ──────────────────────────────────────────────────
    Process {
        id: backendGetProc
        command: ["python3", window.homeDir + "/.hyprconf/hypr/scripts/py/hypr-settings-backend.py", "get"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(text)
                        window.syncBackendData(parsed)
                        window.wallpaperTimestamp = Date.now()
                    } catch(e) {
                        console.log("[settings] Error parsing backend data:", e)
                    }
                }
            }
        }
    }

    function syncBackendData(data) {
        window.backendData = data
        if (data.appearance) {
            window.liveAppearance = JSON.parse(JSON.stringify(data.appearance))
        }
        if (data.input) {
            window.liveInput = JSON.parse(JSON.stringify(data.input))
        }
        if (data.idle) {
            window.liveIdle = JSON.parse(JSON.stringify(data.idle))
        }
        if (data.default_apps) {
            window.liveDefaultApps = data.default_apps
        }
        if (data.startup) {
            window.liveStartupApps = data.startup
        }
        if (data.monitors) {
            window.liveMonitors = data.monitors
        }
        if (data.animations) {
            window.liveAnimations = data.animations
        }
        if (data.curves) {
            window.liveCurves = data.curves
            if (data.curves["elegant_bounce"]) {
                window.selectBezierPreset("elegant_bounce")
            } else if (Object.keys(data.curves).length > 0) {
                window.selectBezierPreset(Object.keys(data.curves)[0])
            }
        }
        if (data.anim_global !== undefined) {
            window.liveAnimGlobal = data.anim_global
        }
        if (data.env_vars) {
            window.liveEnvVars = data.env_vars
        }
        if (data.keybinds) {
            window.liveKeybinds = data.keybinds
        }
        if (data.files) {
            window.liveFiles = data.files
        }
        if (data.avatar) {
            window.liveAvatar = data.avatar
        }
        if (data.sddm) {
            window.liveSddm = data.sddm
        }
    }

    // ── Backend Apply Process ────────────────────────────────────────────────
    Process {
        id: backendApplyProc
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) {
                    try {
                        var res = JSON.parse(text)
                        if (res.status === "ok") {
                            window.toastMessage = "Hyprland Configuration Applied!"
                            window.pendingHyprChanges = ({})
                            window.isDirty = false
                            backendGetProc.running = true
                        } else {
                            window.toastMessage = "Errors applying: " + (res.messages ? res.messages.join(", ") : "Unknown")
                        }
                        window.showSaveToast = true
                        toastTimer.restart()
                    } catch(e) {
                        console.log("[settings] Backend apply parse error:", e)
                    }
                }
            }
        }
    }

    // ── Spotlight Config Save Process ─────────────────────────────────────────
    Process {
        id: spotlightSaveProc
    }

    function saveSpotlightConfig(hyprWin, qsElem) {
        Effects.SpotlightConfig.hyprWindows = hyprWin
        Effects.SpotlightConfig.qsElements = qsElem
        var pySpot = "import sys, json, os\n" +
                     "p = os.path.expanduser('~/.local/share/hyprconf/spotlight.json')\n" +
                     "os.makedirs(os.path.dirname(p), exist_ok=True)\n" +
                     "data = {'hypr_windows': sys.argv[1] == '1', 'qs_elements': sys.argv[2] == '1'}\n" +
                     "with open(p, 'w', encoding='utf-8') as f:\n" +
                     "    json.dump(data, f, indent=2)\n" +
                     "    f.write('\\n')\n"
        spotlightSaveProc.command = [
            "python3", "-c", pySpot,
            hyprWin ? "1" : "0",
            qsElem ? "1" : "0"
        ]
        spotlightSaveProc.running = false
        spotlightSaveProc.running = true
    }

    // ── Lockscreen Config Save/Load ──────────────────────────────────────────
    Process {
        id: loadProc
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || cat \"$2\" 2>/dev/null || echo '{}'", "_", window.configPath, window.fallbackConfigPath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(text)
                        var base = window.getDefaultConfig()
                        window.mergeConfig(base, parsed)
                        window.config = base
                        window.lockscreenLoaded = true
                        window.lockscreenDirty = false
                        if (base.modules) {
                            if (base.modules.weather_city !== undefined) window.liveWeatherCity = base.modules.weather_city
                            if (base.modules.weather_country !== undefined) window.liveWeatherCountry = base.modules.weather_country
                        }
                        window.isDirty = Object.keys(window.pendingHyprChanges).length > 0
                    } catch(e) {
                        console.log("[settings loadProc parse error]", e)
                    }
                }
            }
        }
    }

    Process {
        id: saveProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.indexOf("SUCCESS") !== -1) {
                    window.lockscreenDirty = false
                    window.isDirty = Object.keys(window.pendingHyprChanges).length > 0
                    window.toastMessage = "Lockscreen Settings Saved!"
                    window.showSaveToast = true
                    toastTimer.restart()
                }
            }
        }
        stderr: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    console.log("[settings saveProc error]", text)
                }
            }
        }
        onRunningChanged: {
            if (!running && window.lockscreenDirty) {
                window.lockscreenDirty = false
                window.isDirty = Object.keys(window.pendingHyprChanges).length > 0
                window.toastMessage = "Lockscreen Settings Saved!"
                window.showSaveToast = true
                toastTimer.restart()
            }
        }
    }

    // ── Avatar Picker Process ────────────────────────────────────────────────
    Process {
        id: pickAvatarProc
        command: ["python3", homeDir + "/.hyprconf/hypr/scripts/py/pick-avatar.py"]
        stdout: StdioCollector {
            onTextChanged: {
                if (text && text.trim().length > 0) {
                    try {
                        var res = JSON.parse(text)
                        if (res.status === "success") {
                            window.avatarTimestamp = Date.now()
                            window.toastMessage = "Avatar Updated Successfully!"
                            window.showSaveToast = true
                            toastTimer.restart()
                            if (!window.lockscreenDirty && !loadProc.running) loadProc.running = true
                            backendGetProc.running = true
                        } else if (res.status === "reset") {
                            window.avatarTimestamp = Date.now()
                            window.toastMessage = "Avatar Restored to Default!"
                            window.showSaveToast = true
                            toastTimer.restart()
                            if (!window.lockscreenDirty && !loadProc.running) loadProc.running = true
                            backendGetProc.running = true
                        }
                    } catch(e) {}
                }
            }
        }
    }

    Process {
        id: installSddmAvatarProc
        command: ["python3", homeDir + "/.hyprconf/hypr/scripts/py/hypr-settings-backend.py", "install-sddm-avatar"]
        onRunningChanged: {
            if (!running) {
                backendGetProc.running = true
            }
        }
    }

    Process {
        id: restoreSddmAvatarProc
        command: ["python3", homeDir + "/.hyprconf/hypr/scripts/py/hypr-settings-backend.py", "restore-sddm-avatar"]
        onRunningChanged: {
            if (!running) {
                backendGetProc.running = true
            }
        }
    }

    Process {
        id: resetAvatarProc
        command: ["python3", homeDir + "/.hyprconf/hypr/scripts/py/pick-avatar.py", "--reset"]
        onRunningChanged: {
            if (!running) {
                window.avatarTimestamp = Date.now()
                window.toastMessage = "Avatar Restored to Default!"
                window.showSaveToast = true
                toastTimer.restart()
                if (!window.lockscreenDirty && !loadProc.running) loadProc.running = true
                backendGetProc.running = true
            }
        }
    }

    Timer {
        id: toastTimer
        interval: 3200
        onTriggered: window.showSaveToast = false
    }

    function mergeConfig(base, incoming) {
        for (var k in incoming) {
            if (incoming[k] !== null && typeof incoming[k] === "object" && !Array.isArray(incoming[k])) {
                if (!base[k]) base[k] = {}
                mergeConfig(base[k], incoming[k])
            } else {
                base[k] = incoming[k]
            }
        }
    }

    function markDirty() {
        window.lockscreenDirty = true
        window.isDirty = true
        var cloned = JSON.parse(JSON.stringify(window.config))
        window.config = cloned
    }

    function markHypr(key, value) {
        var p = JSON.parse(JSON.stringify(window.pendingHyprChanges))
        p[key] = value
        window.pendingHyprChanges = p
        window.isDirty = true
    }

    function discardAllChanges() {
        if (window.activeRootNav === 1 && typeof islandSection !== "undefined" && islandSection) {
            islandSection.discardChanges()
            window.isDirty = false
            window.toastMessage = "Dynamic Island Changes Discarded"
            window.showSaveToast = true
            toastTimer.restart()
            return
        }

        if (window.activeRootNav === 2 && typeof widgetsSection !== "undefined" && widgetsSection) {
            widgetsSection.reloadConfig()
            window.isDirty = false
            window.toastMessage = "Widget Changes Discarded"
            window.showSaveToast = true
            toastTimer.restart()
            return
        }

        window.pendingHyprChanges = ({})
        window.lockscreenDirty = false
        window.isDirty = false
        backendGetProc.running = true
        loadProc.running = true
        window.toastMessage = "Changes Discarded"
        window.showSaveToast = true
        toastTimer.restart()
    }

    function applyAllChanges() {
        if (window.activeRootNav === 1 && typeof islandSection !== "undefined" && islandSection) {
            islandSection.applyChanges()
            window.isDirty = false
            window.toastMessage = "Dynamic Island Changes Applied"
            window.showSaveToast = true
            toastTimer.restart()
            return
        }

        if (window.activeRootNav === 2 && typeof widgetsSection !== "undefined" && widgetsSection) {
            widgetsSection.saveWidgetsConfig()
            window.isDirty = false
            return
        }

        var keys = Object.keys(window.pendingHyprChanges)
        if (keys.length > 0) {
            var jsonStr = JSON.stringify(window.pendingHyprChanges)
            backendApplyProc.command = [
                "python3",
                homeDir + "/.hyprconf/hypr/scripts/py/hypr-settings-backend.py",
                "apply",
                jsonStr
            ]
            backendApplyProc.running = true
        }

        // Only persist lockscreen.json when Lockscreen Studio is active or explicitly edited
        // and the file has finished loading; never overwrite lockscreen.json from other tabs.
        if (!window.lockscreenLoaded || (window.activeRootNav !== 4 && !window.lockscreenDirty)) {
            return
        }

        var pySave = "import sys, json, os, tempfile\n" +
                     "try:\n" +
                     "    data = json.loads(sys.argv[1])\n" +
                     "    seen = set()\n" +
                     "    for path in [os.path.expanduser('~/.local/share/hyprconf/lockscreen.json'), os.path.expanduser('~/.hyprconf/quickshell/lockscreen.json')]:\n" +
                     "        real = os.path.realpath(path)\n" +
                     "        if real in seen:\n" +
                     "            continue\n" +
                     "        seen.add(real)\n" +
                     "        d = os.path.dirname(real)\n" +
                     "        os.makedirs(d, exist_ok=True)\n" +
                     "        fd, tmp = tempfile.mkstemp(dir=d, prefix='.lockscreen_', suffix='.tmp')\n" +
                     "        with os.fdopen(fd, 'w', encoding='utf-8') as f:\n" +
                     "            json.dump(data, f, indent=4)\n" +
                     "            f.flush()\n" +
                     "            os.fsync(f.fileno())\n" +
                     "        os.replace(tmp, real)\n" +
                     "    print('SUCCESS')\n" +
                     "except Exception as e:\n" +
                     "    print('ERROR:', e, file=sys.stderr); sys.exit(1)\n"

        saveProc.command = [
            "python3", "-c", pySave,
            JSON.stringify(window.config)
        ]
        saveProc.running = false
        saveProc.running = true
    }

    function updateWidgetPosition(key, normX, normY, preset) {
        if (!window.config.positions) window.config.positions = {}
        if (!window.config.positions[key]) window.config.positions[key] = {}
        window.config.positions[key].x = Number(normX.toFixed(4))
        window.config.positions[key].y = Number(normY.toFixed(4))
        if (preset) {
            window.config.positions[key].preset = preset
        } else {
            window.config.positions[key].preset = "custom"
        }
        if (!window.config.layout) window.config.layout = {}
        window.config.layout.mode = "freeform"
        window.markDirty()
    }

    function updateWidgetScale(key, scale) {
        if (!window.config.positions) window.config.positions = {}
        if (!window.config.positions[key]) window.config.positions[key] = {}
        window.config.positions[key].scale = Math.max(0.5, Math.min(2.5, scale))
        window.markDirty()
    }

    function updateWidgetBackground(key, enabled) {
        if (!window.config) window.config = {}
        if (!window.config.widget_backgrounds) window.config.widget_backgrounds = {}
        window.config.widget_backgrounds[key] = enabled
        window.markDirty()
    }

    function applyPreset(key, presetName) {
        var presets = {
            "top-left": { x: 0.22, y: 0.10 },
            "top-center": { x: 0.50, y: 0.14 },
            "top-right": { x: 0.78, y: 0.10 },
            "center": { x: 0.50, y: 0.50 },
            "bottom-left": { x: 0.24, y: 0.88 },
            "bottom-center": { x: 0.50, y: 0.88 },
            "bottom-right": { x: 0.76, y: 0.88 }
        }
        if (presets[presetName]) {
            updateWidgetPosition(key, presets[presetName].x, presets[presetName].y, presetName)
        }
    }

    // Formatted System Stats string for live preview
    function getSystemStatsString() {
        var parts = []
        var s = (window.config && window.config.stats) ? window.config.stats : {}
        var unit = s.unit_format || "percent"
        var sep = s.separator || "•"
        var d = window.sysStatsData

        if (s.show_uptime !== false) {
            parts.push("Up: " + (d && d.uptime ? d.uptime : "1h 55m"))
        }
        if (s.show_cpu !== false) {
            parts.push("CPU: " + (d && d.cpu_pct !== undefined ? d.cpu_pct + "%" : "14%"))
        }
        if (s.show_ram !== false) {
            var rUsedGb = d ? (d.ram_used_bytes / (1024*1024*1024)).toFixed(1) : "3.8"
            var rTotGb = d ? (d.ram_total_bytes / (1024*1024*1024)).toFixed(1) : "16.0"
            var rPct = d ? d.ram_pct : 24
            if (unit === "gb" || unit === "bytes") parts.push("RAM: " + rUsedGb + " GB")
            else if (unit === "detailed") parts.push("RAM: " + rUsedGb + " / " + rTotGb + " GB")
            else parts.push("RAM: " + rPct + "%")
        }
        if (s.show_disk) {
            var dFreeGb = d ? Math.round(d.disk_free_bytes / (1024*1024*1024)) : 94
            var dFreePct = d ? d.disk_free_pct : 79
            if (unit === "gb" || unit === "bytes") parts.push("Disk: " + dFreeGb + " GB free")
            else parts.push("Disk: " + dFreePct + "% free")
        }
        if (s.show_battery !== false) {
            if (d && d.battery_pct >= 0) parts.push("Bat: " + d.battery_pct + "%")
            else if (!d) parts.push("Bat: 85%")
        }

        if (parts.length === 0) return "System Stats Active"
        return parts.join("  " + sep + "  ")
    }

    // Inline SVG Helpers
    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.alpha(Theme.foreground, 0.55) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')
    readonly property string settingsSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"></circle><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"></path></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"></line><line x1="6" y1="6" x2="18" y2="18"></line></svg>')
    readonly property string checkSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>')
    readonly property string applyCheckSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.on_primary + '" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>')
    readonly property string lockSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>')
    readonly property string userSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/></svg>')
    readonly property string imageSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect width="18" height="18" x="3" y="3" rx="2" ry="2"/><circle cx="9" cy="9" r="2"/><path d="m21 15-3.086-3.086a2 2 0 0 0-2.828 0L6 21"/></svg>')
    readonly property string quoteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21c3 0 7-1 7-8V5c0-1.25-.756-2.017-2-2H4c-1.25 0-2 .75-2 1.972V11c0 1.25.75 2 2 2 1 0 1 0 1 1v1c0 1-1 2-2 2s-1 .008-1 1.031V20c0 1 0 1 1 1z"/><path d="M15 21c3 0 7-1 7-8V5c0-1.25-.757-2.017-2-2h-4c-1.25 0-2 .75-2 1.972V11c0 1.25.75 2 2 2 1 0 1 0 1 1v1c0 1-1 2-2 2s-1 .008-1 1.031V20c0 1 0 1 1 1z"/></svg>')
    readonly property string cloudSunSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="M20 12h2"/><path d="m19.07 4.93-1.41 1.41"/><path d="M15.947 12.65a4 4 0 0 0-5.925-4.128"/><path d="M13 22H7a5 5 0 1 1 4.9-6H13a3 3 0 0 1 0 6z"/></svg>')
    readonly property string moveSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="5 9 2 12 5 15"/><polyline points="9 5 12 2 15 5"/><polyline points="15 19 12 22 9 19"/><polyline points="19 9 22 12 19 15"/><line x1="2" y1="12" x2="22" y2="12"/><line x1="12" y1="2" x2="12" y2="22"/></svg>')
    readonly property string globeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>')
    readonly property string musicSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></svg>')
    readonly property string chartSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/></svg>')
    readonly property string slidersSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="1" y1="14" x2="7" y2="14"/><line x1="9" y1="8" x2="15" y2="8"/><line x1="17" y1="16" x2="23" y2="16"/></svg>')
    readonly property string paletteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="13.5" cy="6.5" r=".5" fill="' + Theme.accent + '"/><circle cx="17.5" cy="10.5" r=".5" fill="' + Theme.accent + '"/><circle cx="8.5" cy="7.5" r=".5" fill="' + Theme.accent + '"/><circle cx="6.5" cy="12.5" r=".5" fill="' + Theme.accent + '"/><path d="M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10c.926 0 1.648-.746 1.648-1.688 0-.437-.18-.835-.437-1.125-.29-.289-.438-.652-.438-1.125a1.64 1.64 0 0 1 1.668-1.668h1.996c3.051 0 5.555-2.503 5.555-5.554C21.965 6.012 17.461 2 12 2z"/></svg>')
    readonly property string crossSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>')
    readonly property string undoSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7v6h6"/><path d="M21 17a9 9 0 0 0-9-9 9 9 0 0 0-6 2.3L3 13"/></svg>')
    readonly property string zapSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>')
    readonly property string restartSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M21.34 15.57a10 10 0 1 1-.57-8.38l5.67-5.67"/></svg>')
    readonly property string powerSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18.36 6.64a9 9 0 1 1-12.73 0"/><line x1="12" y1="2" x2="12" y2="12"/></svg>')

    property real orbitAngle: 0
    NumberAnimation on orbitAngle {
        from: 0
        to: 360
        duration: 12000
        loops: Animation.Infinite
        running: true
    }

    property real avatarScale: 1.0
    SequentialAnimation on avatarScale {
        loops: Animation.Infinite
        running: true
        NumberAnimation { from: 1.0; to: 1.03; duration: 2500; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.03; to: 1.0; duration: 2500; easing.type: Easing.InOutSine }
    }


    function getTabSvg(tabIdx, isSelected) {
        var stroke = isSelected ? Theme.on_primary : Theme.accent
        if (tabIdx === 0) return svgUrl("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + stroke + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><rect x=\"3\" y=\"3\" width=\"18\" height=\"18\" rx=\"2\" ry=\"2\"/><line x1=\"3\" y1=\"9\" x2=\"21\" y2=\"9\"/><line x1=\"9\" y1=\"21\" x2=\"9\" y2=\"9\"/></svg>")
        if (tabIdx === 1) return svgUrl("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + stroke + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><circle cx=\"12\" cy=\"12\" r=\"10\"/><polyline points=\"12 6 12 12 16 14\"/></svg>")
        if (tabIdx === 2) return svgUrl("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + stroke + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><path d=\"M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2\"/><circle cx=\"12\" cy=\"7\" r=\"4\"/></svg>")
        if (tabIdx === 3) return svgUrl("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + stroke + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><rect x=\"3\" y=\"3\" width=\"7\" height=\"7\"/><rect x=\"14\" y=\"3\" width=\"7\" height=\"7\"/><rect x=\"14\" y=\"14\" width=\"7\" height=\"7\"/><rect x=\"3\" y=\"14\" width=\"7\" height=\"7\"/></svg>")
        return svgUrl("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"" + stroke + "\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\"><circle cx=\"13.5\" cy=\"6.5\" r=\".5\" fill=\"" + stroke + "\"/><circle cx=\"17.5\" cy=\"10.5\" r=\".5\" fill=\"" + stroke + "\"/><circle cx=\"8.5\" cy=\"7.5\" r=\".5\" fill=\"" + stroke + "\"/><circle cx=\"6.5\" cy=\"12.5\" r=\".5\" fill=\"" + stroke + "\"/><path d=\"M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10c.926 0 1.648-.746 1.648-1.688 0-.437-.18-.835-.437-1.125-.29-.289-.438-.652-.438-1.125a1.64 1.64 0 0 1 1.668-1.668h1.996c3.051 0 5.555-2.503 5.555-5.554C21.965 6.012 17.461 2 12 2z\"/></svg>")
    }

    property string sidebarQuery: ""

    readonly property var navCategories: [
        {
            code: "01",
            group: "COMPOSITOR",
            items: [
                {
                    rootNav: 0, targetSection: -1, iconIdx: 1,
                    title: "Hyprland Core", subtitle: "Visuals, Motion & Input",
                    keywords: "overview appearance border gap blur shadow glow wobble animation bezier display monitor input mouse touchpad keybind shortcut avatar sddm lua"
                }
            ]
        },
        {
            code: "02",
            group: "DESKTOP SHELL",
            items: [
                {
                    rootNav: 6, targetSection: 14, iconIdx: 14,
                    title: "Top Bar Studio", subtitle: "Panels, Clock & Modules",
                    keywords: "bar top panel capsule workspace media clock tray battery"
                },
                {
                    rootNav: 1, targetSection: 10, iconIdx: 10,
                    title: "Dynamic Island", subtitle: "Notch, Control Center & Cava",
                    keywords: "island notch visualizer cava audio control center quick toggles slider"
                },
                {
                    rootNav: 5, targetSection: 12, iconIdx: 13,
                    title: "Application Dock", subtitle: "Position, Auto-Hide & Pins",
                    keywords: "dock pinned apps autohide magnification icon spacing launcher"
                },
                {
                    rootNav: 2, targetSection: 11, iconIdx: 11,
                    title: "Desktop Widgets", subtitle: "Canvas, Clock & Audio Cards",
                    keywords: "widgets desktop clock player weather system monitor visualizer"
                },
                {
                    rootNav: 4, targetSection: 9, iconIdx: 12,
                    title: "Lockscreen Studio", subtitle: "Auth Canvas & Backdrop",
                    keywords: "lockscreen pam avatar clock quote backdrop vignette"
                },
                {
                    rootNav: 3, targetSection: 7, iconIdx: 9,
                    title: "Weather Engine", subtitle: "Forecast & Solar Radar",
                    keywords: "weather temperature open-meteo city solar forecast"
                }
            ]
        },
        {
            code: "03",
            group: "ECOSYSTEM",
            items: [
                {
                    rootNav: 9, targetSection: 17, iconIdx: 17,
                    title: "Fastfetch Studio", subtitle: "Presets, Logos & Live Preview",
                    keywords: "fastfetch fetch logo ascii preset jsonc terminal"
                },
                {
                    rootNav: 8, targetSection: 16, iconIdx: 16,
                    title: "Plugins & Store", subtitle: "Catalog & Extensions",
                    keywords: "plugin store extension addon catalog"
                },
                {
                    rootNav: 7, targetSection: 15, iconIdx: 15,
                    title: "Updates & Sync", subtitle: "Releases & Dotfiles",
                    keywords: "update release github changelog version dotfile"
                }
            ]
        }
    ]

    readonly property var filteredNavCategories: {
        var q = (window.sidebarQuery || "").trim().toLowerCase()
        var out = []
        for (var i = 0; i < window.navCategories.length; i++) {
            var cat = window.navCategories[i]
            var matched = []
            for (var j = 0; j < cat.items.length; j++) {
                var it = cat.items[j]
                if (!q || it.title.toLowerCase().indexOf(q) !== -1 || it.subtitle.toLowerCase().indexOf(q) !== -1 || it.keywords.indexOf(q) !== -1) {
                    matched.push(it)
                }
            }
            if (matched.length > 0) {
                out.push({ code: cat.code, group: cat.group, items: matched })
            }
        }
        return out
    }

    function activateNavItem(it) {
        if (!it) return
        window.activeRootNav = it.rootNav
        if (it.rootNav === 0) {
            var q = (window.sidebarQuery || "").trim().toLowerCase()
            if (q.length > 0) {
                if ("appearance border gap blur shadow glow wobble".indexOf(q) !== -1 || q.indexOf("blur") !== -1 || q.indexOf("appear") !== -1) window.activeSection = 1
                else if ("animation bezier curve speed".indexOf(q) !== -1 || q.indexOf("anim") !== -1) window.activeSection = 3
                else if ("display monitor".indexOf(q) !== -1 || q.indexOf("monitor") !== -1) window.activeSection = 2
                else if ("input mouse touchpad scroll".indexOf(q) !== -1 || q.indexOf("touch") !== -1) window.activeSection = 4
                else if ("keybind shortcut dispatcher".indexOf(q) !== -1 || q.indexOf("key") !== -1) window.activeSection = 6
                else if ("login avatar sddm face".indexOf(q) !== -1 || q.indexOf("sddm") !== -1 || q.indexOf("avatar") !== -1) window.activeSection = 5
                else if (window.activeSection > 6) window.activeSection = 0
            } else if (window.activeSection > 6) {
                window.activeSection = 0
            }
        } else {
            window.activeSection = it.targetSection
            if (it.rootNav === 1 && typeof islandSection !== "undefined" && islandSection) {
                window.isDirty = islandSection.isDirty
            } else if (it.rootNav === 2 && typeof widgetsSection !== "undefined" && widgetsSection) {
                window.isDirty = widgetsSection.isDirty
            } else {
                window.isDirty = window.lockscreenDirty || Object.keys(window.pendingHyprChanges).length > 0
            }
        }
    }

    function getNavSvg(secIdx, isSelected) {
        var s = isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.68)
        if (secIdx === 0) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"></path><polyline points="14 2 14 8 20 8"></polyline><line x1="16" y1="13" x2="8" y2="13"></line><line x1="16" y1="17" x2="8" y2="17"></line><polyline points="10 9 9 9 8 9"></polyline></svg>')
        if (secIdx === 1) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="13.5" cy="6.5" r=".5" fill="' + s + '"/><circle cx="17.5" cy="10.5" r=".5" fill="' + s + '"/><circle cx="8.5" cy="7.5" r=".5" fill="' + s + '"/><circle cx="6.5" cy="12.5" r=".5" fill="' + s + '"/><path d="M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10c.926 0 1.648-.746 1.648-1.688 0-.437-.18-.835-.437-1.125-.29-.289-.438-.652-.438-1.125a1.64 1.64 0 0 1 1.668-1.668h1.996c3.051 0 5.555-2.503 5.555-5.554C21.965 6.012 17.461 2 12 2z"/></svg>')
        if (secIdx === 2) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2" ry="2"></rect><line x1="8" y1="21" x2="16" y2="21"></line><line x1="12" y1="17" x2="12" y2="21"></line></svg>')
        if (secIdx === 3) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="5 3 19 12 5 21 5 3"></polygon></svg>')
        if (secIdx === 4) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="5" y="2" width="14" height="20" rx="7"></rect><line x1="12" y1="6" x2="12" y2="10"></line></svg>')
        if (secIdx === 5) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="4" width="20" height="16" rx="2"></rect><line x1="6" y1="8" x2="6" y2="8"></line><line x1="10" y1="8" x2="10" y2="8"></line><line x1="14" y1="8" x2="14" y2="8"></line><line x1="18" y1="8" x2="18" y2="8"></line><line x1="6" y1="12" x2="6" y2="12"></line><line x1="10" y1="12" x2="10" y2="12"></line><line x1="14" y1="12" x2="14" y2="12"></line><line x1="18" y1="12" x2="18" y2="12"></line><line x1="7" y1="16" x2="17" y2="16"></line></svg>')
        if (secIdx === 6) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="4 17 10 11 4 5"></polyline><line x1="12" y1="19" x2="20" y2="19"></line></svg>')
        if (secIdx === 7) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"></path><circle cx="12" cy="7" r="4"></circle></svg>')
        if (secIdx === 8) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"></path><polyline points="7 10 12 15 17 10"></polyline><line x1="12" y1="15" x2="12" y2="3"></line></svg>')
        if (secIdx === 9) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="M20 12h2"/><path d="m19.07 4.93-1.41 1.41"/><path d="M15.947 12.65a4 4 0 0 0-5.925-4.128"/><path d="M13 22H7a5 5 0 1 1 4.9-6H13a3 3 0 0 1 0 6z"/></svg>')
        if (secIdx === 10) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="6" width="16" height="6" rx="3"/><line x1="8" y1="16" x2="8" y2="18"/><line x1="12" y1="15" x2="12" y2="19"/><line x1="16" y1="16" x2="16" y2="18"/></svg>')
        if (secIdx === 11) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/></svg>')
        if (secIdx === 12) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>')
        if (secIdx === 13) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="5" width="20" height="14" rx="4"/><circle cx="7" cy="12" r="1.5" fill="' + s + '"/><circle cx="12" cy="12" r="1.5" fill="' + s + '"/><circle cx="17" cy="12" r="1.5" fill="' + s + '"/></svg>')
        if (secIdx === 14) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="5" rx="1.5"/><rect x="4" y="5" width="2" height="1" fill="' + s + '"/><rect x="8" y="5" width="2" height="1" fill="' + s + '"/><rect x="18" y="5" width="2" height="1" fill="' + s + '"/><rect x="2" y="11" width="20" height="10" rx="2" stroke-dasharray="2 2"/></svg>')
        if (secIdx === 15) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"></path><polyline points="7 10 12 15 17 10"></polyline><line x1="12" y1="15" x2="12" y2="3"></line></svg>')
        if (secIdx === 16) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 7h3a1 1 0 0 0 1-1v-1a2 2 0 0 1 4 0v1a1 1 0 0 0 1 1h3a1 1 0 0 1 1 1v3a1 1 0 0 0 1 1h1a2 2 0 0 1 0 4h-1a1 1 0 0 0-1 1v3a1 1 0 0 1-1 1h-3a1 1 0 0 1-1-1v-1a2 2 0 0 0-4 0v1a1 1 0 0 1-1 1h-3a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1h1a2 2 0 0 0 0-4h-1a1 1 0 0 1-1-1v-3a1 1 0 0 1 1-1"/></svg>')
        if (secIdx === 17) return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/></svg>')
        return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + s + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2" ry="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>')
    }

    Item {
        anchors.fill: parent

        // Outer Obsidian HUD Frame & Specular Rim
        Rectangle {
            anchors.fill: parent
            radius: 16
            color: Theme.background
            border.width: 1
            border.color: Theme.alpha(Theme.foreground, 0.09)
            clip: true

            Effects.SpotlightBorder {
                cornerRadius: 16
                borderWidth: 1.6
                spotRadius: 210
                innerWash: 0.03
                proximityMargin: 0
                glowColor: Theme.primary
            }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 32
                anchors.rightMargin: 32
                height: 1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.5; color: Theme.alpha(Theme.accent, 0.35) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }

        // ── TOP HEADER BAR ───────────────────────────────────────────────────
        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 60

            Rectangle {
                anchors.fill: parent
                color: Theme.alpha(Theme.background, 0.52)
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.alpha(Theme.foreground, 0.07)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 14

                Rectangle {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34
                    radius: 10
                    color: Theme.alpha(Theme.accent, 0.14)
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.32)

                    Image {
                        anchors.centerIn: parent
                        width: 18
                        height: 18
                        source: window.settingsSvg
                        sourceSize: Qt.size(36, 36)
                    }
                }

                Column {
                    Layout.fillWidth: true
                    spacing: 2

                    Row {
                        spacing: 8

                        Text {
                            text: "Hyprconf Studio"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 15
                            font.weight: Font.Bold
                        }

                        // Unsaved Changes Pill
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            height: 18
                            width: dirtyText.implicitWidth + 12
                            radius: 9
                            color: Theme.alpha(Theme.error, 0.16)
                            border.width: 1
                            border.color: Theme.alpha(Theme.error, 0.50)
                            visible: window.isDirty

                            Text {
                                id: dirtyText
                                anchors.centerIn: parent
                                text: "• Unsaved"
                                color: Theme.error
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    Text {
                        text: {
                            if (window.activeSection === 0) return "Overview & status of Hyprland Lua configuration files"
                            if (window.activeSection === 1) return "Window layout, borders, rounding, gaps, blur shaders, glow, opacity, shadows, motion blur, and wobble physics"
                            if (window.activeSection === 2) return "Monitors and display scaling configuration"
                            if (window.activeSection === 3) return "Animations toggle, bezier curve controls, and animation speeds"
                            if (window.activeSection === 4) return "Pointer sensitivity, touchpad tap to click, and natural scroll"
                            if (window.activeSection === 5) return "SDDM login screen avatar and desktop user face icons"
                            if (window.activeSection === 6) return "Keyboard shortcuts, modifier combinations, and action dispatchers"
                            if (window.activeSection === 7) return "Real-time atmospheric conditions, generative background simulation, and solar trajectory"
                            if (window.activeSection === 10) return "Dynamic Island notch styling, visualizers, and carousel controls"
                            if (window.activeSection === 11) return "Interactive desktop widgets and real-time canvas configuration"
                            if (window.activeSection === 12) return "Application Dock orientation, auto-hide physics, and pinned launchers"
                            if (window.activeSection === 14) return "Top Bar layout modes, module positions, and obsidian capsule styling"
                            if (window.activeSection === 15) return "Version information, GitHub release discovery, changelogs, and dotfile updates"
                            if (window.activeSection === 16) return "Official plugin catalog, installed modules, and drag & drop installation"
                            if (window.activeSection === 17) return "Edit ~/.local/share/fastfetch presets, logo images, ASCII art, and live terminal preview"
                            return "Interactive drag & drop canvas and lockscreen widget placement"
                        }
                        color: Theme.alpha(Theme.foreground, 0.54)
                        font.family: "Outfit"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                // Discard Button
                Rectangle {
                    Layout.preferredWidth: 78
                    Layout.preferredHeight: 30
                    radius: 9
                    color: discardMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : "transparent"
                    border.width: 1
                    border.color: window.isDirty ? Theme.alpha(Theme.error, 0.45) : Theme.alpha(Theme.foreground, 0.08)
                    opacity: window.isDirty ? 1.0 : 0.45
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "Discard"
                        color: window.isDirty ? Theme.foreground : Theme.muted
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    MouseArea {
                        id: discardMouse
                        anchors.fill: parent
                        enabled: window.isDirty
                        hoverEnabled: true
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: window.discardAllChanges()
                    }
                }

                // Apply Button
                Rectangle {
                    Layout.preferredWidth: 88
                    Layout.preferredHeight: 30
                    radius: 9
                    color: window.isDirty
                        ? (applyMouse.containsMouse ? Theme.primary : Theme.accent)
                        : Theme.alpha(Theme.surface, 0.35)
                    border.width: 1
                    border.color: window.isDirty ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)
                    opacity: window.isDirty ? 1.0 : 0.55
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        anchors.centerIn: parent
                        spacing: 5

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 11
                            height: 11
                            source: window.applyCheckSvg
                            sourceSize: Qt.size(22, 22)
                            visible: window.isDirty
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Apply"
                            color: window.isDirty ? Theme.on_primary : Theme.muted
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }

                    MouseArea {
                        id: applyMouse
                        anchors.fill: parent
                        enabled: window.isDirty
                        hoverEnabled: true
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: window.applyAllChanges()
                    }
                }

                // Close Button
                Rectangle {
                    Layout.preferredWidth: 30
                    Layout.preferredHeight: 30
                    radius: 15
                    color: closeMouse.containsMouse ? Theme.alpha(Theme.error, 0.24) : Theme.alpha(Theme.foreground, 0.04)
                    border.width: 1
                    border.color: closeMouse.containsMouse ? Theme.alpha(Theme.error, 0.70) : Theme.alpha(Theme.foreground, 0.08)

                    Image {
                        anchors.centerIn: parent
                        width: 11
                        height: 11
                        source: window.closeSvg
                        sourceSize: Qt.size(22, 22)
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Qt.quit()
                    }
                }
            }
        }

        // ── BODY: SIDEBAR + MAIN CONTENT AREA ────────────────────────────────
        Item {
            anchors.top: header.bottom
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right

            // ── LEFT NAVIGATION SIDEBAR (STRUCTURED CATEGORIZED HUD) ─────────
            Rectangle {
                id: sidebar
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                width: 238
                color: Theme.alpha(Theme.background, 0.48)

                // Crisp right hairline divider
                Rectangle {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    width: 1
                    color: Theme.alpha(Theme.foreground, 0.07)
                }

                // Quick Jump Search Field
                Rectangle {
                    id: sidebarSearchBox
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.topMargin: 12
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    height: 32
                    radius: 9
                    color: Theme.alpha(Theme.background, 0.56)
                    border.width: 1
                    border.color: sidebarSearchInput.activeFocus ? Theme.alpha(Theme.accent, 0.65) : Theme.alpha(Theme.foreground, 0.08)

                    Image {
                        id: searchIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 12
                        height: 12
                        sourceSize: Qt.size(24, 24)
                        source: window.searchSvg
                    }

                    Text {
                        anchors.left: searchIcon.right
                        anchors.leftMargin: 8
                        anchors.right: clearFilterBtn.visible ? clearFilterBtn.left : parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Filter modules..."
                        color: Theme.alpha(Theme.foreground, 0.38)
                        font.family: "Outfit"
                        font.pixelSize: 11
                        visible: sidebarSearchInput.text.length === 0
                    }

                    TextInput {
                        id: sidebarSearchInput
                        anchors.left: searchIcon.right
                        anchors.leftMargin: 8
                        anchors.right: clearFilterBtn.visible ? clearFilterBtn.left : parent.right
                        anchors.rightMargin: 8
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.foreground
                        font.family: "Outfit"
                        font.pixelSize: 11
                        selectionColor: Theme.alpha(Theme.accent, 0.40)
                        selectedTextColor: Theme.foreground
                        clip: true
                        onTextChanged: window.sidebarQuery = text
                        onAccepted: {
                            var cats = window.filteredNavCategories
                            if (cats && cats.length > 0 && cats[0].items.length > 0) {
                                window.activateNavItem(cats[0].items[0])
                            }
                        }
                    }

                    Rectangle {
                        id: clearFilterBtn
                        visible: sidebarSearchInput.text.length > 0
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        radius: 9
                        color: clrHover.containsMouse ? Theme.alpha(Theme.foreground, 0.14) : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            color: Theme.alpha(Theme.foreground, 0.70)
                            font.family: "Outfit"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: clrHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sidebarSearchInput.text = ""
                        }
                    }
                }

                // Grouped Navigation Tree
                ScrollView {
                    anchors.top: sidebarSearchBox.bottom
                    anchors.topMargin: 8
                    anchors.bottom: sidebarFooter.top
                    anchors.bottomMargin: 6
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    contentWidth: availableWidth
                    clip: true

                    Column {
                        width: parent.width
                        spacing: 12

                        Repeater {
                            model: window.filteredNavCategories

                            delegate: Column {
                                id: catCol
                                required property var modelData
                                width: parent.width
                                spacing: 3

                                // Structured Category Header (e.g. "01 // COMPOSITOR")
                                Row {
                                    width: parent.width
                                    height: 22
                                    leftPadding: 6
                                    rightPadding: 6
                                    spacing: 6

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: catCol.modelData.code
                                        color: Theme.alpha(Theme.accent, 0.85)
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 9
                                        font.weight: Font.Bold
                                    }

                                    Text {
                                        id: catLbl
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: catCol.modelData.group
                                        color: Theme.alpha(Theme.foreground, 0.45)
                                        font.family: "Outfit"
                                        font.pixelSize: 9
                                        font.weight: Font.DemiBold
                                        font.letterSpacing: 1.1
                                    }

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 1
                                        width: Math.max(12, parent.width - catLbl.width - 34)
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: Theme.alpha(Theme.foreground, 0.10) }
                                            GradientStop { position: 1.0; color: "transparent" }
                                        }
                                    }
                                }

                                // Category Items
                                Repeater {
                                    model: catCol.modelData.items

                                    delegate: Rectangle {
                                        id: navTile
                                        required property var modelData
                                        readonly property bool isSelected: window.activeRootNav === modelData.rootNav

                                        width: catCol.width
                                        height: 42
                                        radius: 10
                                        color: isSelected
                                            ? Theme.alpha(Theme.accent, 0.14)
                                            : (navItemMouse.containsMouse ? Theme.alpha(Theme.surface, 0.56) : "transparent")
                                        border.width: isSelected ? 1 : 0
                                        border.color: isSelected ? Theme.alpha(Theme.accent, 0.36) : "transparent"

                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        // Left luminous laser indicator bar
                                        Rectangle {
                                            visible: navTile.isSelected
                                            anchors.left: parent.left
                                            anchors.leftMargin: 3
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 3
                                            height: 18
                                            radius: 1.5
                                            color: Theme.accent
                                        }

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Rectangle {
                                                width: 26
                                                height: 26
                                                radius: 7
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: navTile.isSelected
                                                    ? Theme.alpha(Theme.accent, 0.18)
                                                    : Theme.alpha(Theme.foreground, 0.05)

                                                Image {
                                                    anchors.centerIn: parent
                                                    width: 14
                                                    height: 14
                                                    source: window.getNavSvg(navTile.modelData.iconIdx, navTile.isSelected)
                                                    sourceSize: Qt.size(28, 28)
                                                }
                                            }

                                            Column {
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: parent.width - 36
                                                spacing: 1

                                                Text {
                                                    text: navTile.modelData.title
                                                    color: navTile.isSelected ? Theme.foreground : Theme.alpha(Theme.foreground, 0.85)
                                                    font.family: "Outfit"
                                                    font.pixelSize: 12
                                                    font.weight: navTile.isSelected ? Font.DemiBold : Font.Medium
                                                    elide: Text.ElideRight
                                                    width: parent.width
                                                }

                                                Text {
                                                    text: navTile.modelData.subtitle
                                                    color: navTile.isSelected ? Theme.alpha(Theme.accent, 0.85) : Theme.alpha(Theme.foreground, 0.44)
                                                    font.family: "Outfit"
                                                    font.pixelSize: 9
                                                    elide: Text.ElideRight
                                                    width: parent.width
                                                }
                                            }
                                        }

                                        MouseArea {
                                            id: navItemMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: window.activateNavItem(navTile.modelData)
                                        }
                                    }
                                }
                            }
                        }

                        // Empty filter notice
                        Text {
                            visible: window.filteredNavCategories.length === 0
                            width: parent.width
                            topPadding: 18
                            horizontalAlignment: Text.AlignHCenter
                            text: "No matching modules"
                            color: Theme.alpha(Theme.foreground, 0.45)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }
                    }
                }

                // Compact Bottom Telemetry Strip
                Rectangle {
                    id: sidebarFooter
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    height: 32
                    radius: 9
                    color: Theme.alpha(Theme.surface, 0.36)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.06)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6

                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            color: Theme.accent
                        }

                        Text {
                            text: (window.liveAppearance.layout || "scrolling").toUpperCase()
                            color: Theme.alpha(Theme.foreground, 0.72)
                            font.family: "JetBrains Mono"
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            Layout.fillWidth: true
                        }

                        Text {
                            text: (Theme.variant || "vibrant").toUpperCase()
                            color: Theme.alpha(Theme.accent, 0.90)
                            font.family: "JetBrains Mono"
                            font.pixelSize: 9
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            // ── MAIN CONTENT CONTAINER ───────────────────────────────────────
            Item {
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.left: sidebar.right
                anchors.right: parent.right

                // Horizontal Sub-Tab Bar for Hyprland Core (Modern Segmented HUD Rail)
                Rectangle {
                    id: hyprTabBarContainer
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 46
                    color: Theme.alpha(Theme.background, 0.25)
                    visible: window.activeRootNav === 0

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.alpha(Theme.foreground, 0.06)
                    }

                    Flickable {
                        id: hyprTabFlickable
                        anchors.fill: parent
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.topMargin: 8
                        contentWidth: hyprTabRow.implicitWidth
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        flickableDirection: Flickable.HorizontalFlick

                        WheelHandler {
                            target: hyprTabFlickable
                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                            onWheel: function(event) {
                                var delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x
                                hyprTabFlickable.contentX = Math.max(0, Math.min(hyprTabFlickable.contentWidth - hyprTabFlickable.width, hyprTabFlickable.contentX - delta))
                            }
                        }

                        Row {
                            id: hyprTabRow
                            spacing: 6
                            height: 30

                            Repeater {
                                model: [
                                    { name: "Overview", iconIdx: 0, secIdx: 0 },
                                    { name: "Appearance", iconIdx: 1, secIdx: 1 },
                                    { name: "Animations", iconIdx: 3, secIdx: 3 },
                                    { name: "Display", iconIdx: 2, secIdx: 2 },
                                    { name: "Input & Touchpad", iconIdx: 4, secIdx: 4 },
                                    { name: "Power & Idle", iconIdx: 1, secIdx: 7 },
                                    { name: "Apps & Startup", iconIdx: 3, secIdx: 8 },
                                    { name: "Keybinds", iconIdx: 5, secIdx: 6 },
                                    { name: "Login Avatar", iconIdx: 7, secIdx: 5 }
                                ]

                                Rectangle {
                                    height: 30
                                    radius: 9
                                    readonly property bool isSelected: window.activeSection === modelData.secIdx
                                    implicitWidth: subTabRowContent.implicitWidth + 20
                                    color: isSelected
                                        ? Theme.alpha(Theme.accent, 0.14)
                                        : (subTabMouse.containsMouse ? Theme.alpha(Theme.surface, 0.56) : "transparent")
                                    border.width: isSelected ? 1 : 0
                                    border.color: isSelected
                                        ? Theme.alpha(Theme.accent, 0.38)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Row {
                                        id: subTabRowContent
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 13
                                            height: 13
                                            source: window.getNavSvg(modelData.iconIdx, parent.parent.isSelected)
                                            sourceSize: Qt.size(26, 26)
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.name
                                            color: parent.parent.isSelected ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: parent.parent.isSelected ? Font.DemiBold : Font.Medium
                                        }
                                    }

                                    // Crisp laser accent bar under active tab
                                    Rectangle {
                                        visible: parent.isSelected
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: -1
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 18
                                        height: 2
                                        radius: 1
                                        color: Theme.accent
                                    }

                                    MouseArea {
                                        id: subTabMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            window.activeRootNav = 0
                                            window.activeSection = modelData.secIdx
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    id: hyprContentArea
                    anchors.top: window.activeRootNav === 0 ? hyprTabBarContainer.bottom : parent.top
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    visible: window.activeRootNav === 0

                // =============================================================
                // SECTION 0: OVERVIEW & CONFIG FILES
                // =============================================================
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: availableWidth
                    clip: true
                    visible: window.activeSection === 0

                    Column {
                        width: parent.width
                        spacing: 16

                        SettingCard {
                            title: "Hyprland Configuration Files"
                            description: "Status and paths of the active Lua configuration scripts loaded by Hyprland."

                            Repeater {
                                model: window.liveFiles

                                Rectangle {
                                    width: parent.width
                                    height: 46
                                    radius: 10
                                    color: fileRowHover.containsMouse ? Theme.alpha(Theme.surface, 0.65) : Theme.alpha(Theme.background, 0.48)
                                    border.width: 1
                                    border.color: fileRowHover.containsMouse ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.foreground, 0.06)
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    MouseArea {
                                        id: fileRowHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        spacing: 12

                                        Rectangle {
                                            Layout.preferredWidth: 7
                                            Layout.preferredHeight: 7
                                            radius: 3.5
                                            color: modelData.exists ? Theme.accent : Theme.error
                                        }

                                        Column {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                text: modelData.name
                                                color: Theme.foreground
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            Text {
                                                text: modelData.path
                                                color: Theme.alpha(Theme.foreground, 0.48)
                                                font.family: "JetBrains Mono"
                                                font.pixelSize: 10
                                                elide: Text.ElideMiddle
                                            }
                                        }

                                        Rectangle {
                                            Layout.preferredWidth: 58
                                            Layout.preferredHeight: 20
                                            radius: 10
                                            color: modelData.exists ? Theme.alpha(Theme.accent, 0.14) : Theme.alpha(Theme.error, 0.16)
                                            border.width: 1
                                            border.color: modelData.exists ? Theme.alpha(Theme.accent, 0.36) : Theme.alpha(Theme.error, 0.42)

                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData.exists ? "Active" : "Missing"
                                                color: modelData.exists ? Theme.accent : Theme.error
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "System Actions"
                            description: "Quick operational commands & direct jumps for managing Hyprland and dotfiles."

                            Row {
                                spacing: 10

                                Rectangle {
                                    width: 152
                                    height: 34
                                    radius: 9
                                    color: reloadBtnMouse.containsMouse ? Theme.alpha(Theme.accent, 0.24) : Theme.alpha(Theme.accent, 0.14)
                                    border.width: 1
                                    border.color: reloadBtnMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.accent, 0.42)
                                    Behavior on color { ColorAnimation { duration: 120 } }

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 7
                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 13; height: 13
                                            source: window.refreshSvg
                                            sourceSize: Qt.size(26, 26)
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "Reload Hyprland"
                                            color: Theme.accent
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    MouseArea {
                                        id: reloadBtnMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            reloadProc.running = true
                                            window.toastMessage = "Hyprland Reloaded"
                                            window.showSaveToast = true
                                            toastTimer.restart()
                                        }
                                    }
                                }

                                Rectangle {
                                    width: 146
                                    height: 34
                                    radius: 9
                                    color: appearJumpMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.background, 0.50)
                                    border.width: 1
                                    border.color: appearJumpMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : Theme.alpha(Theme.foreground, 0.08)

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 7
                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 13; height: 13
                                            source: window.paletteSvg
                                            sourceSize: Qt.size(26, 26)
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "Tune Visuals"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }
                                    }

                                    MouseArea {
                                        id: appearJumpMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: window.activeSection = 1
                                    }
                                }

                                Rectangle {
                                    width: 146
                                    height: 34
                                    radius: 9
                                    color: keysJumpMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.background, 0.50)
                                    border.width: 1
                                    border.color: keysJumpMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : Theme.alpha(Theme.foreground, 0.08)

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 7
                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 13; height: 13
                                            source: window.getNavSvg(5, false)
                                            sourceSize: Qt.size(26, 26)
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "Edit Keybinds"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }
                                    }

                                    MouseArea {
                                        id: keysJumpMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: window.activeSection = 6
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // SECTION 1: APPEARANCE (Borders, Rounding, Gaps, Blur, Opacity)
                // =============================================================
                ScrollView {
                    id: appearanceScrollView
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: availableWidth
                    clip: true
                    visible: window.activeSection === 1

                    Column {
                        width: parent.width
                        spacing: 16

                        // Layout Card
                        SettingCard {
                            title: "Window Layout"
                            description: "Select active window tiling engine and column width for scrolling layout."

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                Text {
                                    text: "Layout Engine"
                                    color: Theme.foreground
                                    font.family: "Outfit"
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }

                                ModernDropdown {
                                    model: ["scrolling", "dwindle", "master", "monocle"]
                                    currentValue: window.liveAppearance.layout || "scrolling"
                                    onSelected: function(val) {
                                        window.liveAppearance.layout = val
                                        window.markHypr("layout", val)
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 4
                                visible: (window.liveAppearance.layout || "scrolling") === "scrolling"

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Column Width"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(colWidthSlider.value * 100) + "%"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: colWidthSlider
                                    width: parent.width
                                    from: 0.10
                                    to: 1.00
                                    stepSize: 0.05
                                    value: window.liveAppearance.column_width || 0.8
                                    onMoved: {
                                        window.liveAppearance.column_width = Number(value.toFixed(2))
                                        window.markHypr("column_width", Number(value.toFixed(2)))
                                    }
                                }
                            }
                        }

                        // Window Decoration Card
                        SettingCard {
                            title: "Window Decoration"
                            description: "Configure border thickness, corner roundness, and inner/outer workspace gaps."

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Border Thickness"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(borderSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: borderSlider
                                    width: parent.width
                                    from: 0
                                    to: 16
                                    stepSize: 1
                                    value: window.liveAppearance.border || 2
                                    onMoved: {
                                        window.liveAppearance.border = Math.round(value)
                                        window.markHypr("border_size", Math.round(value))
                                    }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Dual-Tone Active Border"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                    }
                                    Text {
                                        text: "Blend primary and accent palette colors along a 45° gradient border"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: window.liveAppearance.dual_tone_border !== false
                                    onToggled: {
                                        window.liveAppearance.dual_tone_border = checked
                                        window.markHypr("dual_tone_border", checked)
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Corner Rounding"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(roundSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: roundSlider
                                    width: parent.width
                                    from: 0
                                    to: 32
                                    stepSize: 1
                                    value: window.liveAppearance.rounding || 16
                                    onMoved: {
                                        window.liveAppearance.rounding = Math.round(value)
                                        window.markHypr("roundness", Math.round(value))
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Inner Window Gaps"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(innerGapSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: innerGapSlider
                                    width: parent.width
                                    from: 0
                                    to: 30
                                    stepSize: 1
                                    value: window.liveAppearance.inner_gap || 4
                                    onMoved: {
                                        window.liveAppearance.inner_gap = Math.round(value)
                                        window.markHypr("inner_gap", Math.round(value))
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Outer Workspace Gaps"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(outerGapSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: outerGapSlider
                                    width: parent.width
                                    from: 0
                                    to: 40
                                    stepSize: 1
                                    value: window.liveAppearance.outer_gap || 10
                                    onMoved: {
                                        window.liveAppearance.outer_gap = Math.round(value)
                                        window.markHypr("outer_gap", Math.round(value))
                                    }
                                }
                            }
                        }

                        // Border Spotlight Card
                        SettingCard {
                            title: "Border Spotlight"
                            description: "Cursor-reactive border illumination using the active wallpaper primary color."

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Hyprland Window Border Spotlight"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "Highlight window borders near the cursor and stop background tracking when off"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: Effects.SpotlightConfig.hyprWindows
                                    onToggled: window.saveSpotlightConfig(checked, Effects.SpotlightConfig.qsElements)
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Quickshell UI Border Spotlight"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "Highlight borders on Quickshell cards, panels, and modals on hover"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: Effects.SpotlightConfig.qsElements
                                    onToggled: window.saveSpotlightConfig(Effects.SpotlightConfig.hyprWindows, checked)
                                }
                            }
                        }

                        // Window Opacity Card
                        SettingCard {
                            title: "Window Opacity"
                            description: "Adjust transparency levels for active and inactive windows."

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Active Window Opacity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(opacityActSlider.value * 100) + "%"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: opacityActSlider
                                    width: parent.width
                                    from: 0.10
                                    to: 1.00
                                    stepSize: 0.05
                                    value: window.liveAppearance.opacity_act || 0.95
                                    onMoved: {
                                        window.liveAppearance.opacity_act = Number(value.toFixed(2))
                                        window.markHypr("opacity", [Number(value.toFixed(2)), Number(opacityDeactSlider.value.toFixed(2))])
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Inactive Window Opacity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(opacityDeactSlider.value * 100) + "%"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: opacityDeactSlider
                                    width: parent.width
                                    from: 0.10
                                    to: 1.00
                                    stepSize: 0.05
                                    value: window.liveAppearance.opacity_deact || 0.90
                                    onMoved: {
                                        window.liveAppearance.opacity_deact = Number(value.toFixed(2))
                                        window.markHypr("opacity", [Number(opacityActSlider.value.toFixed(2)), Number(value.toFixed(2))])
                                    }
                                }
                            }
                        }

                        // Window Glow Card
                        SettingCard {
                            title: "Window Glow"
                            description: "Per-window ambient glow lighting cast outside active and inactive window frames."

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Enable Window Glow"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "Casts a soft ambient illumination outline using window border colors"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: window.liveAppearance.glow_enabled || false
                                    onToggled: {
                                        window.liveAppearance.glow_enabled = checked
                                        window.markHypr("glow_enabled", checked)
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 12
                                visible: window.liveAppearance.glow_enabled || false

                                // Glow Range
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Glow Range"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Math.round(glowRangeSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: glowRangeSlider
                                        width: parent.width
                                        from: 1
                                        to: 100
                                        stepSize: 1
                                        value: window.liveAppearance.glow_range || 15
                                        onMoved: {
                                            window.liveAppearance.glow_range = Math.round(value)
                                            window.markHypr("glow_range", Math.round(value))
                                        }
                                    }
                                }

                                // Render Power
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Glow Render Power"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Math.round(glowPowerSlider.value) + ""; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    Text {
                                        text: "Falloff exponent curve (1 produces diffuse falloff, 4 creates a compact intense core)."
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                    }

                                    ModernSlider {
                                        id: glowPowerSlider
                                        width: parent.width
                                        from: 1
                                        to: 4
                                        stepSize: 1
                                        value: window.liveAppearance.glow_render_power || 2
                                        onMoved: {
                                            window.liveAppearance.glow_render_power = Math.round(value)
                                            window.markHypr("glow_render_power", Math.round(value))
                                        }
                                    }
                                }
                            }
                        }

                        // Window Background Blur Card
                        SettingCard {
                            title: "Window Background Blur"
                            description: "Hardware-accelerated kawase window background blur, post-processing filters, and visual shader variants."

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Enable Background Blur"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "Blurs content behind transparent and translucent windows"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: window.liveAppearance.blur_enabled !== false
                                    onToggled: {
                                        window.liveAppearance.blur_enabled = checked
                                        window.markHypr("blur_enabled", checked)
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 14
                                visible: window.liveAppearance.blur_enabled !== false

                                // Variant Selector Dropdown
                                RowLayout {
                                    width: parent.width
                                    spacing: 12

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Blur Variant / Algorithm"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            text: "Select shader pipeline (e.g. standard kawase, liquid acrylic, aurora streaks, raindrops, fluid jar, or ripples)"
                                            color: Theme.alpha(Theme.foreground, 0.55)
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    ModernDropdown {
                                        model: ["kawase", "acrylic", "aurora", "drops", "fluid_jar", "frost", "haze", "heat_shimmer", "prism", "ripple", "water"]
                                        currentValue: window.liveAppearance.blur_variant || "kawase"
                                        onSelected: function(val) {
                                            window.liveAppearance.blur_variant = val
                                            window.markHypr("blur_variant", val)
                                        }
                                    }
                                }

                                // Blur Size
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Blur Size (Distance)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Math.round(blurSizeSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: blurSizeSlider
                                        width: parent.width
                                        from: 1
                                        to: 20
                                        stepSize: 1
                                        value: window.liveAppearance.blur_size || 8
                                        onMoved: {
                                            window.liveAppearance.blur_size = Math.round(value)
                                            window.markHypr("blur_size", Math.round(value))
                                        }
                                    }
                                }

                                // Blur Passes
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Blur Passes"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Math.round(blurPassSlider.value) + " passes"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    Text {
                                        text: "Number of downsample/upsample passes. Higher values yield smoother blur at higher GPU load."
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                    }

                                    ModernSlider {
                                        id: blurPassSlider
                                        width: parent.width
                                        from: 0
                                        to: 10
                                        stepSize: 1
                                        value: window.liveAppearance.blur_passes !== undefined ? window.liveAppearance.blur_passes : (window.liveAppearance.blur_pass || 1)
                                        onMoved: {
                                            window.liveAppearance.blur_passes = Math.round(value)
                                            window.markHypr("blur_passes", Math.round(value))
                                        }
                                    }
                                }

                                // Brightness Modulation
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Brightness Modulation"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(blurBrightnessSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: blurBrightnessSlider
                                        width: parent.width
                                        from: 0.0
                                        to: 2.0
                                        stepSize: 0.05
                                        value: window.liveAppearance.blur_brightness !== undefined ? window.liveAppearance.blur_brightness : 1.0
                                        onMoved: {
                                            window.liveAppearance.blur_brightness = Number(value.toFixed(2))
                                            window.markHypr("blur_brightness", Number(value.toFixed(2)))
                                        }
                                    }
                                }

                                // Contrast Modulation
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Contrast Modulation"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(blurContrastSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: blurContrastSlider
                                        width: parent.width
                                        from: 0.0
                                        to: 2.0
                                        stepSize: 0.05
                                        value: window.liveAppearance.blur_contrast !== undefined ? window.liveAppearance.blur_contrast : 0.8916
                                        onMoved: {
                                            window.liveAppearance.blur_contrast = Number(value.toFixed(4))
                                            window.markHypr("blur_contrast", Number(value.toFixed(4)))
                                        }
                                    }
                                }

                                // Noise Texture Amount
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Noise Texture Amount"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(blurNoiseSlider.value).toFixed(4); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: blurNoiseSlider
                                        width: parent.width
                                        from: 0.0
                                        to: 1.0
                                        stepSize: 0.005
                                        value: window.liveAppearance.blur_noise !== undefined ? window.liveAppearance.blur_noise : 0.0117
                                        onMoved: {
                                            window.liveAppearance.blur_noise = Number(value.toFixed(4))
                                            window.markHypr("blur_noise", Number(value.toFixed(4)))
                                        }
                                    }
                                }

                                // Vibrancy Saturation
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Vibrancy Saturation"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(blurVibrancySlider.value).toFixed(4); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: blurVibrancySlider
                                        width: parent.width
                                        from: 0.0
                                        to: 1.0
                                        stepSize: 0.01
                                        value: window.liveAppearance.blur_vibrancy !== undefined ? window.liveAppearance.blur_vibrancy : 0.1696
                                        onMoved: {
                                            window.liveAppearance.blur_vibrancy = Number(value.toFixed(4))
                                            window.markHypr("blur_vibrancy", Number(value.toFixed(4)))
                                        }
                                    }
                                }

                                // Vibrancy Darkness
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Vibrancy Darkness Strength"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(blurVibDarkSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: blurVibDarkSlider
                                        width: parent.width
                                        from: 0.0
                                        to: 1.0
                                        stepSize: 0.02
                                        value: window.liveAppearance.blur_vibrancy_darkness !== undefined ? window.liveAppearance.blur_vibrancy_darkness : 0.0
                                        onMoved: {
                                            window.liveAppearance.blur_vibrancy_darkness = Number(value.toFixed(2))
                                            window.markHypr("blur_vibrancy_darkness", Number(value.toFixed(2)))
                                        }
                                    }
                                }

                                // Compositor Toggles & Advanced Options
                                Column {
                                    width: parent.width
                                    spacing: 10

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Ignore Window Opacity in Blur"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_ignore_opacity !== false
                                            onToggled: {
                                                window.liveAppearance.blur_ignore_opacity = checked
                                                window.markHypr("blur_ignore_opacity", checked)
                                            }
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Compositor Performance Optimizations"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_new_optimizations !== false
                                            onToggled: {
                                                window.liveAppearance.blur_new_optimizations = checked
                                                window.markHypr("blur_new_optimizations", checked)
                                            }
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "X-Ray Mode (Skip tiled windows behind floating blur)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_xray || false
                                            onToggled: {
                                                window.liveAppearance.blur_xray = checked
                                                window.markHypr("blur_xray", checked)
                                            }
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Special Workspace Blur"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_special || false
                                            onToggled: {
                                                window.liveAppearance.blur_special = checked
                                                window.markHypr("blur_special", checked)
                                            }
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Opacity-Proportional Blur"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_proportional || false
                                            onToggled: {
                                                window.liveAppearance.blur_proportional = checked
                                                window.markHypr("blur_proportional", checked)
                                            }
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Blur Popups & Context Menus"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_popups || false
                                            onToggled: {
                                                window.liveAppearance.blur_popups = checked
                                                window.markHypr("blur_popups", checked)
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 4
                                        visible: window.liveAppearance.blur_popups || false

                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Popup Ignore Alpha"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(blurPopupAlphaSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }

                                        ModernSlider {
                                            id: blurPopupAlphaSlider
                                            width: parent.width
                                            from: 0.0
                                            to: 1.0
                                            stepSize: 0.05
                                            value: window.liveAppearance.blur_popups_ignorealpha !== undefined ? window.liveAppearance.blur_popups_ignorealpha : 0.2
                                            onMoved: {
                                                window.liveAppearance.blur_popups_ignorealpha = Number(value.toFixed(2))
                                                window.markHypr("blur_popups_ignorealpha", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Blur Input Methods (fcitx5)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        CapsuleSwitch {
                                            checked: window.liveAppearance.blur_input_methods || false
                                            onToggled: {
                                                window.liveAppearance.blur_input_methods = checked
                                                window.markHypr("blur_input_methods", checked)
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width
                                        spacing: 4
                                        visible: window.liveAppearance.blur_input_methods || false

                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Input Methods Ignore Alpha"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(blurImAlphaSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }

                                        ModernSlider {
                                            id: blurImAlphaSlider
                                            width: parent.width
                                            from: 0.0
                                            to: 1.0
                                            stepSize: 0.05
                                            value: window.liveAppearance.blur_input_methods_ignorealpha !== undefined ? window.liveAppearance.blur_input_methods_ignorealpha : 0.2
                                            onMoved: {
                                                window.liveAppearance.blur_input_methods_ignorealpha = Number(value.toFixed(2))
                                                window.markHypr("blur_input_methods_ignorealpha", Number(value.toFixed(2)))
                                            }
                                        }
                                    }
                                }

                                // ── VARIANT-SPECIFIC CONTROLS ──
                                // 1. Acrylic Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "acrylic"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Acrylic Liquid Glass Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Chromatic Aberration"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(acrylicAberrationSlider.value).toFixed(3); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: acrylicAberrationSlider
                                            width: parent.width; from: 0.0; to: 0.25; stepSize: 0.005
                                            value: window.liveAppearance.blur_acrylic_aberration || 0.025
                                            onMoved: {
                                                window.liveAppearance.blur_acrylic_aberration = Number(value.toFixed(3))
                                                window.markHypr("blur_acrylic_aberration", Number(value.toFixed(3)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Curved Edge Bulb Width"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(acrylicBulbSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: acrylicBulbSlider
                                            width: parent.width; from: 4.0; to: 256.0; stepSize: 2.0
                                            value: window.liveAppearance.blur_acrylic_bulb || 48.0
                                            onMoved: {
                                                window.liveAppearance.blur_acrylic_bulb = Number(value.toFixed(1))
                                                window.markHypr("blur_acrylic_bulb", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Backdrop Optical Clarity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(acrylicClaritySlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: acrylicClaritySlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.02
                                            value: window.liveAppearance.blur_acrylic_clarity || 0.82
                                            onMoved: {
                                                window.liveAppearance.blur_acrylic_clarity = Number(value.toFixed(2))
                                                window.markHypr("blur_acrylic_clarity", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Lens Refraction Displacement"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(acrylicRefractionSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: acrylicRefractionSlider
                                            width: parent.width; from: 0.0; to: 48.0; stepSize: 1.0
                                            value: window.liveAppearance.blur_acrylic_refraction || 24.0
                                            onMoved: {
                                                window.liveAppearance.blur_acrylic_refraction = Number(value.toFixed(1))
                                                window.markHypr("blur_acrylic_refraction", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }

                                // 2. Aurora Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "aurora"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Aurora Borealis Streak Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Aurora Color Intensity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(auroraIntensitySlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: auroraIntensitySlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_aurora_intensity || 0.35
                                            onMoved: {
                                                window.liveAppearance.blur_aurora_intensity = Number(value.toFixed(2))
                                                window.markHypr("blur_aurora_intensity", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Aurora Animation Speed"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(auroraSpeedSlider.value).toFixed(1) + "x"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: auroraSpeedSlider
                                            width: parent.width; from: 0.0; to: 10.0; stepSize: 0.1
                                            value: window.liveAppearance.blur_aurora_speed || 1.0
                                            onMoved: {
                                                window.liveAppearance.blur_aurora_speed = Number(value.toFixed(1))
                                                window.markHypr("blur_aurora_speed", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }

                                // 3. Drops Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "drops"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Raindrops Pane Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Rain Animation Speed"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(dropsSpeedSlider.value).toFixed(1) + "x"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: dropsSpeedSlider
                                            width: parent.width; from: 0.0; to: 10.0; stepSize: 0.2
                                            value: window.liveAppearance.blur_drops_speed || 3.0
                                            onMoved: {
                                                window.liveAppearance.blur_drops_speed = Number(value.toFixed(1))
                                                window.markHypr("blur_drops_speed", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }

                                // 4. Fluid Jar Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "fluid_jar"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Fluid Jar 2D Simulation Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Fluid Refraction Distortion"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(fluidDistortionSlider.value).toFixed(1); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: fluidDistortionSlider
                                            width: parent.width; from: 0.0; to: 10.0; stepSize: 0.2
                                            value: window.liveAppearance.blur_fluid_jar_distortion || 8.0
                                            onMoved: {
                                                window.liveAppearance.blur_fluid_jar_distortion = Number(value.toFixed(1))
                                                window.markHypr("blur_fluid_jar_distortion", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Fluid Fill Level"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(fluidFillSlider.value * 100) + "%"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: fluidFillSlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_fluid_jar_fill_amount || 0.5
                                            onMoved: {
                                                window.liveAppearance.blur_fluid_jar_fill_amount = Number(value.toFixed(2))
                                                window.markHypr("blur_fluid_jar_fill_amount", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Fluid Inertial Mass"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(fluidMassSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: fluidMassSlider
                                            width: parent.width; from: 0.1; to: 10.0; stepSize: 0.1
                                            value: window.liveAppearance.blur_fluid_jar_mass || 1.4
                                            onMoved: {
                                                window.liveAppearance.blur_fluid_jar_mass = Number(value.toFixed(2))
                                                window.markHypr("blur_fluid_jar_mass", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Fluid Precision Multiplier"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(fluidPrecSlider.value).toFixed(1) + "x"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: fluidPrecSlider
                                            width: parent.width; from: 0.5; to: 8.0; stepSize: 0.5
                                            value: window.liveAppearance.blur_fluid_jar_precision || 2.0
                                            onMoved: {
                                                window.liveAppearance.blur_fluid_jar_precision = Number(value.toFixed(1))
                                                window.markHypr("blur_fluid_jar_precision", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Fluid Speed"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(fluidSpeedSlider.value).toFixed(1) + "x"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: fluidSpeedSlider
                                            width: parent.width; from: 0.0; to: 10.0; stepSize: 0.1
                                            value: window.liveAppearance.blur_fluid_jar_speed || 3.7
                                            onMoved: {
                                                window.liveAppearance.blur_fluid_jar_speed = Number(value.toFixed(1))
                                                window.markHypr("blur_fluid_jar_speed", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Fluid Turbulence"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(fluidTurbSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: fluidTurbSlider
                                            width: parent.width; from: 0.0; to: 5.0; stepSize: 0.1
                                            value: window.liveAppearance.blur_fluid_jar_turbulence || 1.2
                                            onMoved: {
                                                window.liveAppearance.blur_fluid_jar_turbulence = Number(value.toFixed(2))
                                                window.markHypr("blur_fluid_jar_turbulence", Number(value.toFixed(2)))
                                            }
                                        }
                                    }
                                }

                                // 5. Glass Sub-Card (Shared by aurora, drops, heat_shimmer, prism)
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: ["aurora", "drops", "heat_shimmer", "prism"].indexOf(window.liveAppearance.blur_variant || "kawase") !== -1

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Glass Substrate Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Glass Refraction Displacement"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(glassRefractionSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: glassRefractionSlider
                                            width: parent.width; from: 0.0; to: 20.0; stepSize: 0.5
                                            value: window.liveAppearance.blur_glass_refraction || 20.0
                                            onMoved: {
                                                window.liveAppearance.blur_glass_refraction = Number(value.toFixed(1))
                                                window.markHypr("blur_glass_refraction", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Glass Relief Roughness"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(glassRoughnessSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: glassRoughnessSlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_glass_roughness || 1.0
                                            onMoved: {
                                                window.liveAppearance.blur_glass_roughness = Number(value.toFixed(2))
                                                window.markHypr("blur_glass_roughness", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Glass Pattern Substrate Size"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(glassSizeSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: glassSizeSlider
                                            width: parent.width; from: 4.0; to: 512.0; stepSize: 4.0
                                            value: window.liveAppearance.blur_glass_size || 40.0
                                            onMoved: {
                                                window.liveAppearance.blur_glass_size = Number(value.toFixed(1))
                                                window.markHypr("blur_glass_size", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }

                                // 6. Haze Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "haze"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Atmospheric Haze Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Pearlescent Sheen Intensity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(hazeIntensitySlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: hazeIntensitySlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_haze_intensity || 0.35
                                            onMoved: {
                                                window.liveAppearance.blur_haze_intensity = Number(value.toFixed(2))
                                                window.markHypr("blur_haze_intensity", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Iridescent Color Shift"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(hazeIridescenceSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: hazeIridescenceSlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_haze_iridescence || 0.7
                                            onMoved: {
                                                window.liveAppearance.blur_haze_iridescence = Number(value.toFixed(2))
                                                window.markHypr("blur_haze_iridescence", Number(value.toFixed(2)))
                                            }
                                        }
                                    }
                                }

                                // 7. Heat Shimmer Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "heat_shimmer"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Heat Shimmer Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Shimmer Animation Speed"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(heatShimmerSpeedSlider.value).toFixed(1) + "x"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: heatShimmerSpeedSlider
                                            width: parent.width; from: 0.0; to: 10.0; stepSize: 0.1
                                            value: window.liveAppearance.blur_heat_shimmer_speed || 1.0
                                            onMoved: {
                                                window.liveAppearance.blur_heat_shimmer_speed = Number(value.toFixed(1))
                                                window.markHypr("blur_heat_shimmer_speed", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }

                                // 8. Ripple Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "ripple"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Click Ripple Wave Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Ripple Duration"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(rippleDurationSlider.value).toFixed(2) + " s"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: rippleDurationSlider
                                            width: parent.width; from: 0.05; to: 5.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_ripple_duration || 0.45
                                            onMoved: {
                                                window.liveAppearance.blur_ripple_duration = Number(value.toFixed(2))
                                                window.markHypr("blur_ripple_duration", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Maximum Ripple Radius"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(rippleRadiusSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: rippleRadiusSlider
                                            width: parent.width; from: 1.0; to: 1000.0; stepSize: 10.0
                                            value: window.liveAppearance.blur_ripple_radius || 400.0
                                            onMoved: {
                                                window.liveAppearance.blur_ripple_radius = Number(value.toFixed(1))
                                                window.markHypr("blur_ripple_radius", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Refraction Impulse Strength"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(rippleStrengthSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: rippleStrengthSlider
                                            width: parent.width; from: 0.0; to: 32.0; stepSize: 1.0
                                            value: window.liveAppearance.blur_ripple_strength || 30.0
                                            onMoved: {
                                                window.liveAppearance.blur_ripple_strength = Number(value.toFixed(1))
                                                window.markHypr("blur_ripple_strength", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Wavefront Width"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(rippleWidthSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: rippleWidthSlider
                                            width: parent.width; from: 1.0; to: 200.0; stepSize: 2.0
                                            value: window.liveAppearance.blur_ripple_width || 32.0
                                            onMoved: {
                                                window.liveAppearance.blur_ripple_width = Number(value.toFixed(1))
                                                window.markHypr("blur_ripple_width", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }

                                // 9. Water Sub-Card
                                Column {
                                    width: parent.width
                                    spacing: 8
                                    visible: (window.liveAppearance.blur_variant || "kawase") === "water"

                                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.accent, 0.15) }

                                    Text {
                                        text: "Heightmap Water Surface Parameters"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Decay Damping"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(waterDampingSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: waterDampingSlider
                                            width: parent.width; from: 0.0; to: 1.0; stepSize: 0.01
                                            value: window.liveAppearance.blur_water_damping || 0.95
                                            onMoved: {
                                                window.liveAppearance.blur_water_damping = Number(value.toFixed(2))
                                                window.markHypr("blur_water_damping", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Maximum Wave Duration"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(waterDurationSlider.value).toFixed(1) + " s"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: waterDurationSlider
                                            width: parent.width; from: 0.5; to: 60.0; stepSize: 0.5
                                            value: window.liveAppearance.blur_water_duration || 12.0
                                            onMoved: {
                                                window.liveAppearance.blur_water_duration = Number(value.toFixed(1))
                                                window.markHypr("blur_water_duration", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Pointer Perturbation Radius"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(waterRadiusSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: waterRadiusSlider
                                            width: parent.width; from: 1.0; to: 1000.0; stepSize: 5.0
                                            value: window.liveAppearance.blur_water_radius || 20.0
                                            onMoved: {
                                                window.liveAppearance.blur_water_radius = Number(value.toFixed(1))
                                                window.markHypr("blur_water_radius", Number(value.toFixed(1)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Water Propagation Speed"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Number(waterSpeedSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: waterSpeedSlider
                                            width: parent.width; from: 0.0; to: 10.0; stepSize: 0.05
                                            value: window.liveAppearance.blur_water_speed || 0.76
                                            onMoved: {
                                                window.liveAppearance.blur_water_speed = Number(value.toFixed(2))
                                                window.markHypr("blur_water_speed", Number(value.toFixed(2)))
                                            }
                                        }
                                    }

                                    Column {
                                        width: parent.width; spacing: 4
                                        RowLayout {
                                            width: parent.width
                                            Text { text: "Wave Injection Strength"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; Layout.fillWidth: true }
                                            Text { text: Math.round(waterStrengthSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                        }
                                        ModernSlider {
                                            id: waterStrengthSlider
                                            width: parent.width; from: 0.0; to: 32.0; stepSize: 1.0
                                            value: window.liveAppearance.blur_water_strength || 32.0
                                            onMoved: {
                                                window.liveAppearance.blur_water_strength = Number(value.toFixed(1))
                                                window.markHypr("blur_water_strength", Number(value.toFixed(1)))
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Window Shadows Card
                        SettingCard {
                            title: "Window Shadows"
                            description: "Drop shadows cast by active and floating windows."

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Shadow Range"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: Math.round(shadowSlider.value) + " px"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: shadowSlider
                                    width: parent.width
                                    from: 0
                                    to: 60
                                    stepSize: 2
                                    value: window.liveAppearance.shadow_range || 0
                                    onMoved: {
                                        window.liveAppearance.shadow_range = Math.round(value)
                                        window.markHypr("shadow", Math.round(value))
                                    }
                                }
                            }
                        }

                        // Motion Blur Card
                        SettingCard {
                            title: "Motion Blur"
                            description: "Hardware-accelerated motion blur rendered on moving and resizing windows."

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Enable Motion Blur"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "Applies directional blur trails to windows during motion"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: window.liveAppearance.motion_blur_enabled || false
                                    onToggled: {
                                        window.liveAppearance.motion_blur_enabled = checked
                                        window.markHypr("motion_blur_enabled", checked)
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 4
                                visible: window.liveAppearance.motion_blur_enabled || false

                                RowLayout {
                                    width: parent.width
                                    Text {
                                        text: "Blur Samples"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: Math.round(mbSamplesSlider.value) + " samples"
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        font.weight: Font.DemiBold
                                    }
                                }

                                Text {
                                    text: "Higher samples provide clearer, smoother blur at the expense of GPU compute."
                                    color: Theme.alpha(Theme.foreground, 0.50)
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                }

                                ModernSlider {
                                    id: mbSamplesSlider
                                    width: parent.width
                                    from: 1
                                    to: 64
                                    stepSize: 1
                                    value: window.liveAppearance.motion_blur_samples || 7
                                    onMoved: {
                                        window.liveAppearance.motion_blur_samples = Math.round(value)
                                        window.markHypr("motion_blur_samples", Math.round(value))
                                    }
                                }
                            }
                        }

                        // Window Wobble Physics Card
                        SettingCard {
                            title: "Window Wobble Physics"
                            description: "Spring-mesh jelly physics animation when moving and resizing windows."

                            RowLayout {
                                width: parent.width
                                spacing: 16

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text {
                                        text: "Enable Window Wobble"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: "Deforms windows with organic spring jelly physics when dragging or resizing"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: window.liveAppearance.wobble_enabled || false
                                    onToggled: {
                                        window.liveAppearance.wobble_enabled = checked
                                        window.markHypr("wobble_enabled", checked)
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 12
                                visible: window.liveAppearance.wobble_enabled || false

                                // Mesh Vertices Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Mesh Vertices per Edge"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Math.round(wobbleMeshSlider.value) + " vertices"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: wobbleMeshSlider
                                        width: parent.width
                                        from: 2
                                        to: 32
                                        stepSize: 1
                                        value: window.liveAppearance.wobble_mesh || 12
                                        onMoved: {
                                            window.liveAppearance.wobble_mesh = Math.round(value)
                                            window.markHypr("wobble_mesh", Math.round(value))
                                        }
                                    }
                                }

                                // Spring Stiffness Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Spring Stiffness"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(wobbleStiffnessSlider.value).toFixed(0); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: wobbleStiffnessSlider
                                        width: parent.width
                                        from: 10
                                        to: 1000
                                        stepSize: 5
                                        value: window.liveAppearance.wobble_stiffness || 200
                                        onMoved: {
                                            window.liveAppearance.wobble_stiffness = Number(value.toFixed(1))
                                            window.markHypr("wobble_stiffness", Number(value.toFixed(1)))
                                        }
                                    }
                                }

                                // Spring Damping Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Spring Damping"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(wobbleDampingSlider.value).toFixed(1); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: wobbleDampingSlider
                                        width: parent.width
                                        from: 0
                                        to: 1000
                                        stepSize: 1
                                        value: window.liveAppearance.wobble_damping || 12
                                        onMoved: {
                                            window.liveAppearance.wobble_damping = Number(value.toFixed(1))
                                            window.markHypr("wobble_damping", Number(value.toFixed(1)))
                                        }
                                    }
                                }

                                // Spring Mass Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Spring Mass"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(wobbleMassSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: wobbleMassSlider
                                        width: parent.width
                                        from: 0.01
                                        to: 100.0
                                        stepSize: 0.1
                                        value: window.liveAppearance.wobble_mass || 1.0
                                        onMoved: {
                                            window.liveAppearance.wobble_mass = Number(value.toFixed(2))
                                            window.markHypr("wobble_mass", Number(value.toFixed(2)))
                                        }
                                    }
                                }

                                // Impulse Intensity Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Deformation Impulse Intensity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(wobbleIntensitySlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    ModernSlider {
                                        id: wobbleIntensitySlider
                                        width: parent.width
                                        from: 0.0
                                        to: 2.0
                                        stepSize: 0.05
                                        value: window.liveAppearance.wobble_intensity || 0.2
                                        onMoved: {
                                            window.liveAppearance.wobble_intensity = Number(value.toFixed(2))
                                            window.markHypr("wobble_intensity", Number(value.toFixed(2)))
                                        }
                                    }
                                }

                                // Position Stability Epsilon Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Position Stability Epsilon"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(wobbleValEpsSlider.value).toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    Text {
                                        text: "Position delta threshold below which spring wobble settles into rest state."
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                    }

                                    ModernSlider {
                                        id: wobbleValEpsSlider
                                        width: parent.width
                                        from: 0.01
                                        to: 100.0
                                        stepSize: 0.05
                                        value: window.liveAppearance.wobble_value_epsilon || 0.25
                                        onMoved: {
                                            window.liveAppearance.wobble_value_epsilon = Number(value.toFixed(2))
                                            window.markHypr("wobble_value_epsilon", Number(value.toFixed(2)))
                                        }
                                    }
                                }

                                // Velocity Stability Epsilon Slider
                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Velocity Stability Epsilon"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: Number(wobbleVelEpsSlider.value).toFixed(1); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }

                                    Text {
                                        text: "Speed threshold below which residual oscillation stops instantly."
                                        color: Theme.alpha(Theme.foreground, 0.50)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                    }

                                    ModernSlider {
                                        id: wobbleVelEpsSlider
                                        width: parent.width
                                        from: 0.1
                                        to: 1000.0
                                        stepSize: 0.5
                                        value: window.liveAppearance.wobble_velocity_epsilon || 2.0
                                        onMoved: {
                                            window.liveAppearance.wobble_velocity_epsilon = Number(value.toFixed(1))
                                            window.markHypr("wobble_velocity_epsilon", Number(value.toFixed(1)))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // SECTION 2: DISPLAY / MONITORS
                // =============================================================
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: availableWidth
                    clip: true
                    visible: window.activeSection === 2

                    property int monUiRev: 0

                    Column {
                        width: parent.width
                        spacing: 16

                        // ── Multi-Monitor Topology & Interactive Arrangement Canvas ───────────
                        SettingCard {
                            title: "Display Arrangement & Orientation"
                            description: "Drag monitors to position them spatially or pick an alignment preset. Rotating a display to 90° or 270° automatically switches its aspect to vertical Portrait."

                            RowLayout {
                                width: parent.width
                                spacing: 8

                                Repeater {
                                    model: [
                                        { id: "horizontal", label: "Extend Right" },
                                        { id: "left", label: "Extend Left" },
                                        { id: "vertical", label: "Stack Vertical" },
                                        { id: "auto", label: "Auto Layout" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.preferredHeight: 28
                                        implicitWidth: presetLbl.implicitWidth + 20
                                        radius: 8
                                        color: presetMouse.containsMouse ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.background, 0.55)
                                        border.width: 1
                                        border.color: presetMouse.containsMouse ? Theme.alpha(Theme.accent, 0.55) : Theme.alpha(Theme.foreground, 0.12)
                                        Text {
                                            id: presetLbl
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: presetMouse.containsMouse ? Theme.accent : Theme.foreground
                                        }
                                        MouseArea {
                                            id: presetMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: window.arrangeMonitorsPreset(modelData.id)
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Rectangle {
                                    Layout.preferredHeight: 28
                                    implicitWidth: detectRow.implicitWidth + 18
                                    radius: 8
                                    color: detectMouse.containsMouse ? Theme.alpha(Theme.accent, 0.18) : Theme.alpha(Theme.surface, 0.65)
                                    border.width: 1
                                    border.color: Theme.alpha(Theme.accent, 0.35)
                                    RowLayout {
                                        id: detectRow
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Text { text: "Detect Displays"; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.accent }
                                    }
                                    MouseArea {
                                        id: detectMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: if (!backendGetProc.running) backendGetProc.running = true
                                    }
                                }
                            }

                            // Spatial Canvas
                            Rectangle {
                                id: topoCanvas
                                width: parent.width
                                height: 210
                                radius: 14
                                color: Theme.alpha(Theme.background, 0.72)
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.10)
                                clip: true

                                readonly property real previewScale: {
                                    var mons = window.liveMonitors || []
                                    var maxSpanW = 2400
                                    var maxSpanH = 1400
                                    var activeCount = 0
                                    for (var i = 0; i < mons.length; i++) {
                                        if (mons[i].output === "") continue
                                        activeCount++
                                        var d = window.monitorLogicalDims(mons[i])
                                        maxSpanW = Math.max(maxSpanW, d.w * Math.max(2, activeCount) + 400)
                                        maxSpanH = Math.max(maxSpanH, d.h + 400)
                                    }
                                    return Math.min((width - 40) / maxSpanW, (height - 40) / maxSpanH, 0.085)
                                }

                                // Subtle grid lines
                                Canvas {
                                    anchors.fill: parent
                                    onPaint: {
                                        var ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        ctx.strokeStyle = Theme.alpha(Theme.foreground, 0.05)
                                        ctx.lineWidth = 1
                                        for (var gx = 24; gx < width; gx += 28) {
                                            ctx.beginPath(); ctx.moveTo(gx, 0); ctx.lineTo(gx, height); ctx.stroke()
                                        }
                                        for (var gy = 24; gy < height; gy += 28) {
                                            ctx.beginPath(); ctx.moveTo(0, gy); ctx.lineTo(width, gy); ctx.stroke()
                                        }
                                    }
                                }

                                Repeater {
                                    model: {
                                        var res = []
                                        var src = window.liveMonitors || []
                                        for (var i = 0; i < src.length; i++) {
                                            if (src[i].output !== "") res.push(src[i])
                                        }
                                        return res
                                    }
                                    delegate: Rectangle {
                                        id: monBox
                                        required property var modelData
                                        required property int index

                                        readonly property var dims: window.monitorLogicalDims(modelData)
                                        readonly property var coords: window.monitorCoords(modelData, index * 1920)
                                        readonly property bool isPortrait: (parseInt(modelData.transform || 0, 10) % 2) === 1
                                        readonly property bool isPrimaryBox: index === 0

                                        width: Math.max(64, dims.w * topoCanvas.previewScale)
                                        height: Math.max(54, dims.h * topoCanvas.previewScale)
                                        x: Math.max(12, Math.min(topoCanvas.width - width - 12, (topoCanvas.width * 0.5 - (dims.w * topoCanvas.previewScale * 0.5)) + coords.x * topoCanvas.previewScale))
                                        y: Math.max(12, Math.min(topoCanvas.height - height - 12, (topoCanvas.height * 0.5 - (dims.h * topoCanvas.previewScale * 0.5)) + coords.y * topoCanvas.previewScale))
                                        radius: 10
                                        color: monDrag.containsMouse || monDrag.drag.active ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.88)
                                        border.width: isPrimaryBox || monDrag.drag.active ? 1.5 : 1
                                        border.color: isPrimaryBox || monDrag.drag.active ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 3
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: modelData.output
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.Bold
                                                color: Theme.foreground
                                            }
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: monBox.dims.w + "×" + monBox.dims.h + (monBox.isPortrait ? " (Vert)" : "")
                                                font.family: "JetBrainsMono Nerd Font, monospace"
                                                font.pixelSize: 9
                                                color: monBox.isPortrait ? Theme.accent : Theme.muted
                                            }
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: String(modelData.position || "auto")
                                                font.family: "JetBrainsMono Nerd Font, monospace"
                                                font.pixelSize: 9
                                                color: Theme.alpha(Theme.foreground, 0.72)
                                            }
                                        }

                                        MouseArea {
                                            id: monDrag
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.OpenHandCursor
                                            drag.target: monBox
                                            drag.minimumX: 10
                                            drag.maximumX: topoCanvas.width - monBox.width - 10
                                            drag.minimumY: 10
                                            drag.maximumY: topoCanvas.height - monBox.height - 10
                                            onReleased: {
                                                var rawX = Math.round(((monBox.x - (topoCanvas.width * 0.5 - monBox.width * 0.5)) / topoCanvas.previewScale) / 10) * 10
                                                var rawY = Math.round(((monBox.y - (topoCanvas.height * 0.5 - monBox.height * 0.5)) / topoCanvas.previewScale) / 10) * 10
                                                var newPos = rawX + "x" + rawY
                                                modelData.position = newPos
                                                window.updateMonitorPending(modelData.output, modelData.mode, modelData.scale, newPos, modelData.transform, modelData.mirror)
                                                window.liveMonitors = window.liveMonitors.slice()
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Repeater {
                            model: window.liveMonitors

                            SettingCard {
                                id: monCard
                                readonly property var monItem: modelData
                                readonly property int baseRot: parseInt(monItem.transform || 0, 10) % 4
                                readonly property bool isFlipped: parseInt(monItem.transform || 0, 10) >= 4
                                readonly property bool isPortrait: (baseRot % 2) === 1
                                title: (monItem.output ? (monItem.output + (monItem.description ? (" — " + monItem.description) : "")) : "Fallback Default Monitor (*)")
                                description: isPortrait
                                    ? "Portrait vertical orientation active (" + (baseRot * 90) + "°). Width and height are swapped automatically."
                                    : "Resolution, refresh rate, orientation (" + (baseRot * 90) + "°), position, and display scaling."

                                RowLayout {
                                    width: parent.width
                                    spacing: 16

                                    Text { text: "Mode / Resolution"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }

                                    ModernDropdown {
                                        model: monItem.available_resolutions || ["1920x1080", "1680x1050", "1280x720"]
                                        currentValue: {
                                            var m = String(monItem.mode || "")
                                            return m.indexOf("@") !== -1 ? m.split("@")[0] : m
                                        }
                                        onSelected: function(val) {
                                            var curHz = "60.0"
                                            if (monItem.available_refresh && monItem.available_refresh[val] && monItem.available_refresh[val].length > 0) {
                                                curHz = String(monItem.available_refresh[val][0]).replace(/\s*Hz$/i, "").trim()
                                            }
                                            var newMode = val + "@" + curHz
                                            monItem.mode = newMode
                                            window.updateMonitorPending(monItem.output, newMode, monItem.scale, monItem.position, monItem.transform, monItem.mirror)
                                            window.liveMonitors = window.liveMonitors.slice()
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 16

                                    Text { text: "Refresh Rate"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }

                                    ModernDropdown {
                                        model: {
                                            var curRes = String(monItem.mode || "").split("@")[0]
                                            if (monItem.available_refresh && monItem.available_refresh[curRes]) {
                                                return monItem.available_refresh[curRes]
                                            }
                                            return ["60.0", "75.0", "120.0", "144.0"]
                                        }
                                        currentValue: {
                                            var parts = String(monItem.mode || "").split("@")
                                            return parts.length > 1 ? (parts[1].replace(/\s*Hz$/i, "").trim() + " Hz") : "60.0"
                                        }
                                        onSelected: function(val) {
                                            var curRes = String(monItem.mode || "").split("@")[0]
                                            var cleanHz = String(val).replace(/\s*Hz$/i, "").trim()
                                            var newMode = curRes + "@" + cleanHz
                                            monItem.mode = newMode
                                            window.updateMonitorPending(monItem.output, newMode, monItem.scale, monItem.position, monItem.transform, monItem.mirror)
                                        }
                                    }
                                }

                                // ── Monitor Orientation / Rotation (0°, 90° Vertical, 180°, 270° Vertical) ──
                                Column {
                                    width: parent.width
                                    spacing: 8

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Monitor Orientation / Rotation"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text {
                                            text: (monCard.baseRot === 1 ? "90° Vertical (Portrait)" :
                                                   monCard.baseRot === 2 ? "180° Flipped" :
                                                   monCard.baseRot === 3 ? "270° Vertical (Flipped)" : "0° Landscape (Normal)") + (monCard.isFlipped ? " + Mirror Flip" : "")
                                            color: Theme.accent
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    RowLayout {
                                        width: parent.width
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { rot: 0, label: "Landscape", sub: "0°" },
                                                { rot: 1, label: "Vertical", sub: "90°" },
                                                { rot: 2, label: "Inverted", sub: "180°" },
                                                { rot: 3, label: "Vertical", sub: "270°" }
                                            ]
                                            delegate: Rectangle {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 54
                                                radius: 10
                                                readonly property bool selected: monCard.baseRot === modelData.rot
                                                color: selected ? Theme.alpha(Theme.accent, 0.20) : (rotBtnMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.background, 0.55))
                                                border.width: selected ? 1.5 : 1
                                                border.color: selected ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                                                Column {
                                                    anchors.centerIn: parent
                                                    spacing: 3
                                                    // Mini orientation glyph (horizontal vs vertical rectangle)
                                                    Rectangle {
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        width: (modelData.rot % 2 === 1) ? 10 : 18
                                                        height: (modelData.rot % 2 === 1) ? 16 : 11
                                                        radius: 2
                                                        color: "transparent"
                                                        border.width: 1.5
                                                        border.color: parent.parent.selected ? Theme.accent : Theme.alpha(Theme.foreground, 0.72)
                                                    }
                                                    Text {
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        text: modelData.label + " " + modelData.sub
                                                        font.family: "Outfit"
                                                        font.pixelSize: 11
                                                        font.weight: parent.parent.selected ? Font.Bold : Font.Medium
                                                        color: parent.parent.selected ? Theme.accent : Theme.foreground
                                                    }
                                                }

                                                MouseArea {
                                                    id: rotBtnMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        var nextTr = modelData.rot + (monCard.isFlipped ? 4 : 0)
                                                        monItem.transform = nextTr
                                                        window.updateMonitorPending(monItem.output, monItem.mode, monItem.scale, monItem.position, nextTr, monItem.mirror)
                                                        window.liveMonitors = window.liveMonitors.slice()
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 16

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text { text: "Horizontal Flip"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text { text: "Flip image horizontally (adds Hyprland transform +4)"; color: Theme.muted; font.family: "Outfit"; font.pixelSize: 11; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                                    }

                                    CapsuleSwitch {
                                        checked: monCard.isFlipped
                                        onToggled: function(val) {
                                            var nextTr = monCard.baseRot + (val ? 4 : 0)
                                            monItem.transform = nextTr
                                            window.updateMonitorPending(monItem.output, monItem.mode, monItem.scale, monItem.position, nextTr, monItem.mirror)
                                            window.liveMonitors = window.liveMonitors.slice()
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 16

                                    Text { text: "Display Position"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }

                                    ModernDropdown {
                                        model: ["auto", "0x0", "1920x0", "-1920x0", "2560x0", "0x1080", "0x-1080"]
                                        currentValue: String(monItem.position || "auto")
                                        onSelected: function(val) {
                                            monItem.position = val
                                            window.updateMonitorPending(monItem.output, monItem.mode, monItem.scale, val, monItem.transform, monItem.mirror)
                                            window.liveMonitors = window.liveMonitors.slice()
                                        }
                                    }
                                }

                                RowLayout {
                                    width: parent.width
                                    spacing: 16
                                    visible: (window.liveMonitors ? window.liveMonitors.length : 0) > 1 && monItem.output !== ""

                                    Text { text: "Mirror Display"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }

                                    ModernDropdown {
                                        model: {
                                            var opts = ["None (Extended)"]
                                            var src = window.liveMonitors || []
                                            for (var i = 0; i < src.length; i++) {
                                                if (src[i].output && src[i].output !== monItem.output) opts.push(src[i].output)
                                            }
                                            return opts
                                        }
                                        currentValue: (monItem.mirror && monItem.mirror.length > 0) ? monItem.mirror : "None (Extended)"
                                        onSelected: function(val) {
                                            var mirVal = (val === "None (Extended)") ? "" : val
                                            monItem.mirror = mirVal
                                            window.updateMonitorPending(monItem.output, monItem.mode, monItem.scale, monItem.position, monItem.transform, mirVal)
                                        }
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 4

                                    RowLayout {
                                        width: parent.width
                                        Text { text: "Display Scaling"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                        Text {
                                            text: scaleSlider.value.toFixed(2) + "x"
                                            color: Theme.accent
                                            font.family: "Outfit"
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                    }

                                    ModernSlider {
                                        id: scaleSlider
                                        width: parent.width
                                        from: 0.50
                                        to: 2.50
                                        stepSize: 0.05
                                        value: (typeof monItem.scale === "number") ? monItem.scale : 1.0
                                        onMoved: {
                                            var s = Number(value.toFixed(2))
                                            monItem.scale = s
                                            window.updateMonitorPending(monItem.output, monItem.mode, s, monItem.position, monItem.transform, monItem.mirror)
                                            window.liveMonitors = window.liveMonitors.slice()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // SECTION 3: ANIMATIONS
                // =============================================================
                ScrollView {
                    id: animScrollView
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: availableWidth
                    clip: true
                    visible: window.activeSection === 3

                    Column {
                        width: parent.width
                        spacing: 16

                        // ── 1. Global Animations Master Switch ─────────────────
                        SettingCard {
                            title: "Master Animation Toggle"
                            description: "Globally enable or disable all window, workspace, and layer animations in Hyprland."

                            RowLayout {
                                width: parent.width

                                Text {
                                    text: "Enable Hyprland Animations"
                                    color: Theme.foreground
                                    font.family: "Outfit"
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }

                                CapsuleSwitch {
                                    checked: window.liveAnimGlobal
                                    onToggled: {
                                        window.liveAnimGlobal = checked
                                        window.markHypr("anim_global", checked)
                                    }
                                }
                            }
                        }

                        // ── 2. Wallpaper Sketch & Contour Transition Switch ────
                        SettingCard {
                            title: "Wallpaper Sketch & Drawing Transition"
                            description: "Dynamic dual-pass line-art contour drawing sweep across the screen before blooming into full color wallpaper."

                            RowLayout {
                                width: parent.width

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3

                                    Text {
                                        text: "Enable 2-Stage Sketch Transition"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                    }

                                    Text {
                                        text: "Sweeps an obsidian sketch of characters/art across the display (~0.6s), then smoothly blooms into full color"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }
                                }

                                CapsuleSwitch {
                                    checked: window.liveAppearance.sketch_transition !== false
                                    onToggled: {
                                        window.liveAppearance.sketch_transition = checked
                                        window.markHypr("sketch_transition", checked)
                                    }
                                }
                            }
                        }

                        // ── 3. Interactive Cubic Bezier Graph & Live Runner ─────
                        SettingCard {
                            title: "Cubic Bezier Velocity Curve & Easing Simulator"
                            description: "Interactive visual cubic bezier curve editor with active control points (P₀, P₁, P₂, P₃) and real-time physical easing runner."

                            RowLayout {
                                width: parent.width
                                spacing: 20

                                // Left: Bezier Curve Graph (Wide domain with bounce & recoil support)
                                BezierGraph {
                                    id: bezierVisualizer
                                    Layout.preferredWidth: 340
                                    Layout.preferredHeight: 340
                                    p1x: window.animInspectorP1x
                                    p1y: window.animInspectorP1y
                                    p2x: window.animInspectorP2x
                                    p2y: window.animInspectorP2y
                                    curveName: window.animInspectorCurve

                                    onP1xChanged: window.animInspectorP1x = p1x
                                    onP1yChanged: window.animInspectorP1y = p1y
                                    onP2xChanged: window.animInspectorP2x = p2x
                                    onP2yChanged: window.animInspectorP2y = p2y
                                }

                                // Right: Curve Presets, Coordinates, and Live Motion Runner
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 14

                                    // Presets Title, + New Curve Action & Badges
                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        RowLayout {
                                            width: parent.width

                                            Text {
                                                text: "CURVE PRESETS & CUSTOM BEZIERS"
                                                color: Theme.alpha(Theme.accent, 0.85)
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                                font.letterSpacing: 1.0
                                                Layout.fillWidth: true
                                            }

                                            // + New Custom Curve Button
                                            Rectangle {
                                                height: 24
                                                radius: 12
                                                implicitWidth: newCurveBtnRow.implicitWidth + 16
                                                color: newCurveMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.accent, 0.15)
                                                border.width: 1
                                                border.color: Theme.accent
                                                Behavior on color { ColorAnimation { duration: 120 } }

                                                RowLayout {
                                                    id: newCurveBtnRow
                                                    anchors.centerIn: parent
                                                    spacing: 4

                                                    Text {
                                                        text: window.showNewCurveCreator ? "✕" : "+"
                                                        color: newCurveMouse.containsMouse ? Theme.on_primary : Theme.accent
                                                        font.family: "Outfit"
                                                        font.pixelSize: 11
                                                        font.weight: Font.Bold
                                                    }

                                                    Text {
                                                        text: window.showNewCurveCreator ? "Cancel" : "New Curve"
                                                        color: newCurveMouse.containsMouse ? Theme.on_primary : Theme.accent
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                        font.weight: Font.DemiBold
                                                    }
                                                }

                                                MouseArea {
                                                    id: newCurveMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        window.showNewCurveCreator = !window.showNewCurveCreator
                                                        if (window.showNewCurveCreator) {
                                                            newCurveField.text = ""
                                                            newCurveField.forceActiveFocus()
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Inline Custom Curve Creator Box
                                        Rectangle {
                                            visible: window.showNewCurveCreator
                                            width: parent.width
                                            height: 42
                                            radius: 10
                                            color: Theme.alpha(Theme.surface, 0.70)
                                            border.width: 1
                                            border.color: Theme.accent

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.margins: 6
                                                spacing: 8

                                                Text {
                                                    text: "Name:"
                                                    color: Theme.alpha(Theme.foreground, 0.70)
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                }

                                                Rectangle {
                                                    Layout.fillWidth: true
                                                    height: 30
                                                    radius: 6
                                                    color: Theme.alpha(Theme.background, 0.75)
                                                    border.width: 1
                                                    border.color: newCurveField.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.15)

                                                    TextInput {
                                                        id: newCurveField
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 8
                                                        anchors.rightMargin: 8
                                                        verticalAlignment: TextInput.AlignVCenter
                                                        font.family: "Outfit"
                                                        font.pixelSize: 11
                                                        color: Theme.foreground
                                                        clip: true

                                                        Text {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 8
                                                            verticalAlignment: Text.AlignVCenter
                                                            text: "e.g. snappy_bounce, extra_recoil"
                                                            color: Theme.alpha(Theme.foreground, 0.35)
                                                            font.family: "Outfit"
                                                            font.pixelSize: 11
                                                            visible: !newCurveField.text && !newCurveField.activeFocus
                                                        }

                                                        Keys.onReturnPressed: createBtnMouse.clicked(null)
                                                    }
                                                }

                                                Rectangle {
                                                    width: 72
                                                    height: 30
                                                    radius: 6
                                                    color: createBtnMouse.containsMouse ? Theme.primary : Theme.accent
                                                    Behavior on color { ColorAnimation { duration: 120 } }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "Create"
                                                        color: Theme.on_primary
                                                        font.family: "Outfit"
                                                        font.pixelSize: 11
                                                        font.weight: Font.DemiBold
                                                    }

                                                    MouseArea {
                                                        id: createBtnMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            if (newCurveField.text.trim().length > 0) {
                                                                var success = window.createCustomCurve(newCurveField.text.trim())
                                                                if (success) {
                                                                    window.showNewCurveCreator = false
                                                                    newCurveField.text = ""
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Flow {
                                            width: parent.width
                                            spacing: 8

                                            Repeater {
                                                model: Object.keys(window.liveCurves).length > 0 ? Object.keys(window.liveCurves) : ["elegant_bounce", "fluent_decel", "md3_decel", "md3_accel", "backward", "linear"]

                                                Rectangle {
                                                    height: 28
                                                    radius: 14
                                                    readonly property bool isSelected: window.animInspectorCurve === modelData
                                                    readonly property bool isDefault: ["elegant_bounce", "fluent_decel", "md3_decel", "md3_accel", "backward", "linear"].indexOf(modelData) !== -1
                                                    implicitWidth: presetPillRow.implicitWidth + 22
                                                    color: isSelected
                                                        ? Theme.accent
                                                        : (presetMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.surface, 0.45))
                                                    border.width: 1
                                                    border.color: isSelected ? Theme.accent : Theme.alpha(Theme.accent, 0.20)
                                                    Behavior on color { ColorAnimation { duration: 120 } }

                                                    RowLayout {
                                                        id: presetPillRow
                                                        anchors.centerIn: parent
                                                        spacing: 6

                                                        Text {
                                                            text: modelData
                                                            color: parent.parent.isSelected ? Theme.on_primary : Theme.foreground
                                                            font.family: "Outfit"
                                                            font.pixelSize: 11
                                                            font.weight: parent.parent.isSelected ? Font.DemiBold : Font.Normal
                                                        }

                                                        // Quick delete badge for custom user curves
                                                        Text {
                                                            visible: !parent.parent.isDefault
                                                            text: "✕"
                                                            color: parent.parent.isSelected ? Theme.alpha(Theme.on_primary, 0.70) : Theme.alpha(Theme.foreground, 0.50)
                                                            font.family: "Outfit"
                                                            font.pixelSize: 10
                                                            font.weight: Font.Bold

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                anchors.margins: -4
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: window.deleteCustomCurve(modelData)
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: presetMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            window.selectBezierPreset(modelData)
                                                            runnerAnimation.restart()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Coordinates Display & Save Button
                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 56
                                        radius: 10
                                        color: Theme.alpha(Theme.surface, 0.50)
                                        border.width: 1
                                        border.color: Theme.alpha(Theme.foreground, 0.10)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            spacing: 12

                                            Column {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Text {
                                                    text: "Active Bezier Curve: " + window.animInspectorCurve
                                                    color: Theme.foreground
                                                    font.family: "Outfit"
                                                    font.pixelSize: 12
                                                    font.weight: Font.DemiBold
                                                }
                                                Text {
                                                    text: "P₁(" + window.animInspectorP1x.toFixed(2) + ", " + window.animInspectorP1y.toFixed(2) + ")  •  P₂(" + window.animInspectorP2x.toFixed(2) + ", " + window.animInspectorP2y.toFixed(2) + ")"
                                                    color: Theme.alpha(Theme.foreground, 0.65)
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                }
                                            }

                                            // Save Curve Button
                                            Rectangle {
                                                width: 106
                                                height: 32
                                                radius: 8
                                                color: saveCurveMouse.containsMouse ? Theme.primary : Theme.accent
                                                Behavior on color { ColorAnimation { duration: 120 } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Apply Curve"
                                                    color: Theme.on_primary
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                    font.weight: Font.DemiBold
                                                }

                                                MouseArea {
                                                    id: saveCurveMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        window.saveCurrentCurve()
                                                        window.toastMessage = "Curve '" + window.animInspectorCurve + "' queued"
                                                        window.showSaveToast = true
                                                        toastTimer.restart()
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Real-Time Motion Runner
                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        RowLayout {
                                            width: parent.width

                                            Text {
                                                text: "LIVE MOTION PROGRESSION (EASING RUNNER)"
                                                color: Theme.alpha(Theme.accent, 0.85)
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                                font.weight: Font.DemiBold
                                                font.letterSpacing: 1.0
                                                Layout.fillWidth: true
                                            }

                                            Text {
                                                readonly property real ey: window.evalBezier(window.runnerTime, window.animInspectorP1x, window.animInspectorP1y, window.animInspectorP2x, window.animInspectorP2y)
                                                text: "Window Position: " + Math.round(ey * 100) + "%" + (ey > 1.0 ? " (Overshoot)" : (ey < 0.0 ? " (Recoil)" : ""))
                                                color: ey > 1.0 ? "#f59e0b" : (ey < 0.0 ? "#3b82f6" : Theme.accent)
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                            }
                                        }

                                        // Runner Track
                                        Rectangle {
                                            id: runnerTrackBox
                                            width: parent.width
                                            height: 48
                                            radius: 10
                                            color: Theme.alpha(Theme.background, 0.80)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.accent, 0.25)
                                            clip: true

                                            readonly property real startX: 28
                                            readonly property real pillW: 44
                                            readonly property real maxTravel: width - pillW - 36
                                            readonly property real targetSpan: maxTravel * 0.72

                                            // Start line (0%)
                                            Rectangle {
                                                x: runnerTrackBox.startX
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: 2
                                                height: 24
                                                radius: 1
                                                color: Theme.alpha(Theme.foreground, 0.25)
                                            }

                                            // Shaded Overshoot & Bounce Zone (Past 100%)
                                            Rectangle {
                                                x: runnerTrackBox.startX + runnerTrackBox.targetSpan + runnerPill.width
                                                y: 2
                                                width: parent.width - x - 2
                                                height: parent.height - 4
                                                radius: 8
                                                color: Theme.alpha("#f59e0b", 0.10)
                                                border.width: 1
                                                border.color: Theme.alpha("#f59e0b", 0.25)

                                                Text {
                                                    anchors.right: parent.right
                                                    anchors.rightMargin: 8
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: "OVERSHOOT ZONE"
                                                    color: Theme.alpha("#f59e0b", 0.65)
                                                    font.family: "Outfit"
                                                    font.pixelSize: 8
                                                    font.weight: Font.Bold
                                                    font.letterSpacing: 0.8
                                                }
                                            }

                                            // 100% Target Finish Line (Resting Position)
                                            Rectangle {
                                                id: targetLine
                                                x: runnerTrackBox.startX + runnerTrackBox.targetSpan + runnerPill.width
                                                y: 4
                                                width: 2
                                                height: parent.height - 8
                                                radius: 1
                                                color: Theme.accent
                                            }

                                            Text {
                                                anchors.right: targetLine.left
                                                anchors.rightMargin: 6
                                                anchors.top: parent.top
                                                anchors.topMargin: 4
                                                text: "100% TARGET"
                                                color: Theme.alpha(Theme.accent, 0.90)
                                                font.family: "Outfit"
                                                font.pixelSize: 8
                                                font.weight: Font.Bold
                                                font.letterSpacing: 0.8
                                            }

                                            // The gliding window pill
                                            Rectangle {
                                                id: runnerPill
                                                readonly property real currentProg: window.evalBezier(window.runnerTime, window.animInspectorP1x, window.animInspectorP1y, window.animInspectorP2x, window.animInspectorP2y)

                                                x: Math.max(4, Math.min(runnerTrackBox.width - width - 6, runnerTrackBox.startX + runnerTrackBox.targetSpan * currentProg))
                                                anchors.verticalCenter: parent.verticalCenter
                                                width: runnerTrackBox.pillW
                                                height: 30
                                                radius: 7
                                                color: currentProg > 1.0 ? "#f59e0b" : Theme.accent
                                                border.width: 1.5
                                                border.color: Theme.on_primary

                                                Behavior on color { ColorAnimation { duration: 100 } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Win"
                                                    color: Theme.on_primary
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                    font.weight: Font.Bold
                                                }
                                            }
                                        }

                                        // Runner Controls Row
                                        RowLayout {
                                            width: parent.width
                                            spacing: 10

                                            // Replay Button
                                            Rectangle {
                                                width: 76
                                                height: 28
                                                radius: 6
                                                color: replayMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.surface, 0.50)
                                                border.width: 1
                                                border.color: Theme.alpha(Theme.accent, 0.30)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "▶ Replay"
                                                    color: Theme.foreground
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                }

                                                MouseArea {
                                                    id: replayMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: runnerAnimation.restart()
                                                }
                                            }

                                            // Loop Toggle
                                            Row {
                                                spacing: 6
                                                CapsuleSwitch {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    checked: window.runnerLoop
                                                    onToggled: {
                                                        window.runnerLoop = checked
                                                        if (!checked) {
                                                            runnerAnimation.stop()
                                                            window.runnerTime = 1.0
                                                        } else {
                                                            runnerAnimation.restart()
                                                        }
                                                    }
                                                }
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: "Loop Motion"
                                                    color: Theme.alpha(Theme.foreground, 0.70)
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                }
                                            }

                                            Item { Layout.fillWidth: true }

                                            // Duration Pills
                                            Text {
                                                text: "Duration:"
                                                color: Theme.alpha(Theme.foreground, 0.60)
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                            }

                                            Repeater {
                                                model: [
                                                    { label: "1.0s", ms: 1000 },
                                                    { label: "1.6s", ms: 1600 },
                                                    { label: "2.5s", ms: 2500 }
                                                ]

                                                Rectangle {
                                                    height: 24
                                                    radius: 12
                                                    implicitWidth: durText.implicitWidth + 14
                                                    readonly property bool isCur: window.runnerDurationMs === modelData.ms
                                                    color: isCur ? Theme.accent : Theme.alpha(Theme.surface, 0.50)
                                                    border.width: 1
                                                    border.color: isCur ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                                                    Text {
                                                        id: durText
                                                        anchors.centerIn: parent
                                                        text: modelData.label
                                                        color: parent.isCur ? Theme.on_primary : Theme.foreground
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            window.runnerDurationMs = modelData.ms
                                                            runnerAnimation.restart()
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── 3. Animation Elements Grid (2 Columns) ─────────────
                        SettingCard {
                            title: "Animation Directives & Styles (Grid Layout)"
                            description: "Configure duration, cubic bezier curve, and visual transition style for each Hyprland window, workspace, and layer element."

                            Grid {
                                columns: 2
                                spacing: 14
                                width: parent.width

                                Repeater {
                                    model: window.liveAnimations

                                    Rectangle {
                                        width: (parent.width - 14) / 2
                                        height: 184
                                        radius: 12
                                        color: Theme.alpha(Theme.surface, 0.50)
                                        border.width: 1
                                        border.color: Theme.alpha(Theme.accent, 0.20)

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 14
                                            spacing: 8

                                            // Row 1: Leaf Badge, Name, and Toggle Switch
                                            RowLayout {
                                                width: parent.width

                                                Rectangle {
                                                    height: 22
                                                    width: badgeText.implicitWidth + 12
                                                    radius: 11
                                                    color: Theme.alpha(Theme.accent, 0.18)
                                                    border.width: 1
                                                    border.color: Theme.alpha(Theme.accent, 0.40)

                                                    Text {
                                                        id: badgeText
                                                        anchors.centerIn: parent
                                                        text: window.getLeafMeta(modelData.leaf).badge
                                                        color: Theme.accent
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                        font.weight: Font.DemiBold
                                                    }
                                                }

                                                Text {
                                                    text: modelData.leaf
                                                    color: Theme.foreground
                                                    font.family: "Outfit"
                                                    font.pixelSize: 13
                                                    font.weight: Font.DemiBold
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                }

                                                CapsuleSwitch {
                                                    checked: (modelData.enabled !== undefined) ? modelData.enabled : true
                                                    onToggled: {
                                                        modelData.enabled = checked
                                                        window.updateAnimLeafPending(modelData.leaf, modelData.speed, modelData.bezier, modelData.style, checked)
                                                    }
                                                }
                                            }

                                            // Row 2: Speed / Duration Slider
                                            RowLayout {
                                                width: parent.width
                                                Text {
                                                    text: "Speed: " + Number(speedSlider.value).toFixed(1) + " s"
                                                    color: Theme.accent
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                    Layout.fillWidth: true
                                                }
                                            }

                                            ModernSlider {
                                                id: speedSlider
                                                width: parent.width
                                                from: 0.5
                                                to: 15.0
                                                stepSize: 0.5
                                                value: modelData.speed || 5.0
                                                onMoved: {
                                                    modelData.speed = Number(value.toFixed(1))
                                                    window.updateAnimLeafPending(modelData.leaf, modelData.speed, modelData.bezier, modelData.style, modelData.enabled)
                                                }
                                            }

                                            // Row 3: Bezier Curve & Style Dropdowns
                                            RowLayout {
                                                width: parent.width
                                                spacing: 10

                                                Column {
                                                    Layout.fillWidth: true
                                                    spacing: 3
                                                    Text {
                                                        text: "Bezier Curve"
                                                        color: Theme.alpha(Theme.foreground, 0.60)
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                    }
                                                    ModernDropdown {
                                                        width: parent.width
                                                        model: Object.keys(window.liveCurves).length > 0 ? Object.keys(window.liveCurves) : ["elegant_bounce", "fluent_decel", "md3_decel", "md3_accel", "backward", "linear"]
                                                        currentValue: modelData.bezier || "fluent_decel"
                                                        onSelected: function(val) {
                                                            modelData.bezier = val
                                                            window.updateAnimLeafPending(modelData.leaf, modelData.speed, val, modelData.style, modelData.enabled)
                                                        }
                                                    }
                                                }

                                                Column {
                                                    Layout.fillWidth: true
                                                    spacing: 3
                                                    Text {
                                                        text: "Animation Style"
                                                        color: Theme.alpha(Theme.foreground, 0.60)
                                                        font.family: "Outfit"
                                                        font.pixelSize: 10
                                                    }
                                                    ModernDropdown {
                                                        width: parent.width
                                                        model: window.getStyleOptionsForLeaf(modelData.leaf)
                                                        currentValue: modelData.style || (modelData.leaf === "borderangle" ? "loop" : (modelData.leaf.indexOf("workspace") >= 0 ? "slidevert" : "slide"))
                                                        onSelected: function(val) {
                                                            modelData.style = val
                                                            window.updateAnimLeafPending(modelData.leaf, modelData.speed, modelData.bezier, val, modelData.enabled)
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

                // =============================================================
                // SECTION 4: INPUT & TOUCHPAD
                // =============================================================
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: availableWidth
                    clip: true
                    visible: window.activeSection === 4

                    Column {
                        width: parent.width
                        spacing: 16

                        SettingCard {
                            title: "Pointer & Sensitivity"
                            description: "Mouse and touchpad acceleration curve offset (-1.0 to 1.0)."

                            Column {
                                width: parent.width
                                spacing: 4

                                RowLayout {
                                    width: parent.width
                                    Text { text: "Pointer Sensitivity"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                    Text { text: sensSlider.value.toFixed(2); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }

                                ModernSlider {
                                    id: sensSlider
                                    width: parent.width
                                    from: -1.0
                                    to: 1.0
                                    stepSize: 0.05
                                    value: window.liveInput.sensitivity || 0.0
                                    onMoved: {
                                        window.liveInput.sensitivity = Number(value.toFixed(2))
                                        window.markHypr("input_sensitivity", Number(value.toFixed(2)))
                                    }
                                }
                            }
                        }

                        SettingCard {
                            title: "Touchpad & Keyboard Options"
                            description: "Toggle natural scrolling, tap-to-click, and typing palm rejection."

                            RowLayout {
                                width: parent.width
                                Text { text: "Natural Scrolling (Inverted)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                CapsuleSwitch {
                                    checked: window.liveInput.natural_scroll
                                    onToggled: { window.updateInputBoolPending("natural_scroll", checked) }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Text { text: "Tap to Click"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                CapsuleSwitch {
                                    checked: window.liveInput.tap_to_click
                                    onToggled: { window.updateInputBoolPending("tap_to_click", checked) }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Text { text: "Disable Touchpad While Typing"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                CapsuleSwitch {
                                    checked: window.liveInput.disable_while_typing
                                    onToggled: { window.updateInputBoolPending("disable_while_typing", checked) }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Text { text: "Left-Handed Mode (Swap Buttons)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                CapsuleSwitch {
                                    checked: window.liveInput.left_handed
                                    onToggled: { window.updateInputBoolPending("left_handed", checked) }
                                }
                            }

                            RowLayout {
                                width: parent.width
                                Text { text: "Numlock Enabled by Default"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 13; Layout.fillWidth: true }
                                CapsuleSwitch {
                                    checked: window.liveInput.numlock_by_default
                                    onToggled: { window.updateInputBoolPending("numlock_by_default", checked) }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // =============================================================
                // SECTION 5: LOGIN & DESKTOP AVATAR
                // =============================================================
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: availableWidth
                    clip: true
                    visible: window.activeSection === 5

                    Column {
                        width: parent.width
                        spacing: 16

                        // SDDM Theme Compatibility & Switcher Banner
                        SettingCard {
                            title: "SDDM Display Manager Theme"
                            description: "SDDM login screen user avatar icons require the SilentSDDM theme."

                            Rectangle {
                                width: parent.width
                                height: sddmAlertCol.implicitHeight + 24
                                radius: 10
                                color: window.liveSddm.is_silent_sddm ? Theme.alpha(Theme.accent, 0.12) : Theme.alpha(Theme.error, 0.12)
                                border.width: 1
                                border.color: window.liveSddm.is_silent_sddm ? Theme.alpha(Theme.accent, 0.40) : Theme.alpha(Theme.error, 0.40)

                                Column {
                                    id: sddmAlertCol
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    RowLayout {
                                        width: parent.width
                                        spacing: 8
                                        Rectangle {
                                            width: 20; height: 20; radius: 10
                                            color: Theme.alpha(window.liveSddm.is_silent_sddm ? Theme.accent : Theme.error, 0.22)
                                            Text {
                                                anchors.centerIn: parent
                                                text: window.liveSddm.is_silent_sddm ? "OK" : "!"
                                                color: window.liveSddm.is_silent_sddm ? Theme.accent : Theme.error
                                                font.family: "Outfit"
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                            }
                                        }
                                        Text {
                                            text: window.liveSddm.is_silent_sddm
                                                ? "SilentSDDM is active as the default SDDM theme."
                                                : "SilentSDDM is not active. Current SDDM theme: " + (window.liveSddm.current_theme || "default")
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        wrapMode: Text.WordWrap
                                        text: window.liveSddm.is_silent_sddm
                                            ? "Your display manager will display your configured login avatar seamlessly."
                                            : (window.liveSddm.silent_sddm_available
                                                ? "SilentSDDM is available on your system (/usr/share/sddm/themes/SilentSDDM). You can set it as your active theme below to unlock login avatar installation."
                                                : "SilentSDDM theme is not installed in /usr/share/sddm/themes/.")
                                        color: Theme.alpha(Theme.foreground, 0.75)
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                    }

                                    RowLayout {
                                        width: parent.width
                                        spacing: 10
                                        visible: !window.liveSddm.is_silent_sddm && window.liveSddm.silent_sddm_available

                                        Rectangle {
                                            width: 230
                                            height: 32
                                            radius: 6
                                            color: setSddmThemeMouse.containsMouse ? Theme.primary : Theme.accent

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Set SilentSDDM as Active Theme"
                                                color: Theme.on_primary
                                                font.family: "Outfit"
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                id: setSddmThemeMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    setSddmThemeProc.running = true
                                                    window.toastMessage = "Terminal launched to set SDDM theme"
                                                    window.showSaveToast = true
                                                    toastTimer.restart()
                                                }
                                            }
                                        }

                                        Text {
                                            text: "(Requires administrator/sudo privileges — will prompt in terminal)"
                                            color: Theme.alpha(Theme.foreground, 0.50)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                        }
                                    }
                                }
                            }
                        }


                        SettingCard {
                            title: "User Profile & Avatars"
                            description: "Configure profile image used for the SDDM Login Screen and Desktop Lockscreen."

                            RowLayout {
                                width: parent.width
                                spacing: 20

                                // Avatar Preview Image
                                Rectangle {
                                    Layout.preferredWidth: 100
                                    Layout.preferredHeight: 100
                                    radius: 50
                                    color: Theme.alpha(Theme.surface, 0.8)
                                    border.width: 2
                                    border.color: Theme.accent

                                    Item {
                                        id: avatarCircleMask
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        visible: false
                                        layer.enabled: true
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: width / 2
                                            color: "black"
                                        }
                                    }

                                    Image {
                                        id: sec7AvatarImg
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        source: window.avatarPath
                                        sourceSize: Qt.size(256, 256)
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                        visible: false
                                    }

                                    MultiEffect {
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        source: sec7AvatarImg
                                        maskEnabled: true
                                        maskSource: avatarCircleMask
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: (window.liveAvatar.username ? window.liveAvatar.username : "User")
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 18
                                        font.weight: Font.Bold
                                    }

                                    Text {
                                        text: "Lockscreen Avatar: " + (window.liveAvatar.local_face_exists ? "Installed" : "Default") + "\nSDDM Login Avatar: " + (window.liveAvatar.sddm_face_exists ? "Installed" : "Default")
                                        color: Theme.alpha(Theme.foreground, 0.65)
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                    }

                                    Flow {
                                        width: parent.width
                                        spacing: 10

                                        Rectangle {
                                            width: 135
                                            height: 34
                                            radius: 8
                                            color: Theme.alpha(Theme.accent, 0.25)
                                            border.width: 1
                                            border.color: Theme.accent

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Choose Image..."
                                                color: Theme.accent
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: pickAvatarProc.running = true
                                            }
                                        }

                                        Rectangle {
                                            width: 155
                                            height: 34
                                            radius: 8
                                            opacity: window.liveSddm.is_silent_sddm ? 1.0 : 0.40
                                            enabled: window.liveSddm.is_silent_sddm
                                            color: Theme.alpha(Theme.surface, 0.8)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.accent, 0.5)

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Set as SDDM Avatar"
                                                color: Theme.foreground
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: window.liveSddm.is_silent_sddm
                                                cursorShape: window.liveSddm.is_silent_sddm ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                                                onClicked: {
                                                    if (!window.liveSddm.is_silent_sddm) {
                                                        window.toastMessage = "SilentSDDM must be active to set SDDM avatar"
                                                        window.showSaveToast = true
                                                        toastTimer.restart()
                                                        return
                                                    }
                                                    installSddmAvatarProc.running = true
                                                    window.toastMessage = "Terminal launched for SDDM Avatar"
                                                    window.showSaveToast = true
                                                    toastTimer.restart()
                                                }
                                            }
                                        }

                                        Rectangle {
                                            width: 165
                                            height: 34
                                            radius: 8
                                            opacity: window.liveSddm.is_silent_sddm ? 1.0 : 0.40
                                            enabled: window.liveSddm.is_silent_sddm
                                            color: Theme.alpha(Theme.surface, 0.8)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.foreground, 0.2)
                                            visible: !!(window.liveAvatar && window.liveAvatar.sddm_face_backup_exists)

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Restore SDDM Backup"
                                                color: Theme.alpha(Theme.foreground, 0.8)
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: window.liveSddm.is_silent_sddm
                                                cursorShape: window.liveSddm.is_silent_sddm ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                                                onClicked: {
                                                    if (!window.liveSddm.is_silent_sddm) return
                                                    restoreSddmAvatarProc.running = true
                                                    window.toastMessage = "Terminal launched to restore SDDM backup"
                                                    window.showSaveToast = true
                                                    toastTimer.restart()
                                                }
                                            }
                                        }

                                        Rectangle {
                                            width: 135
                                            height: 34
                                            radius: 8
                                            color: Theme.alpha(Theme.error, 0.15)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.error, 0.4)

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Reset to Default"
                                                color: Theme.error
                                                font.family: "Outfit"
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: resetAvatarProc.running = true
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // SECTION 6: KEYBINDINGS MANAGER
                // =============================================================
                Loader {
                    id: keybindsSectionLoader
                    anchors.fill: parent
                    active: (window.activeRootNav === 0 && window.activeSection === 6) || (keybindsSectionLoader.status === Loader.Ready)
                    visible: window.activeSection === 6
                    source: "KeybindsSection.qml"
                }

                // =============================================================
                // SECTION 7: POWER, IDLE & NOTIFICATION RULES
                // =============================================================
                Loader {
                    id: systemIdleSectionLoader
                    anchors.fill: parent
                    active: (window.activeRootNav === 0 && window.activeSection === 7) || (systemIdleSectionLoader.status === Loader.Ready)
                    visible: window.activeSection === 7
                    source: "SystemIdleSection.qml"
                }

                // =============================================================
                // SECTION 8: DEFAULT APPLICATIONS & STARTUP MANAGER
                // =============================================================
                Loader {
                    id: systemAppsSectionLoader
                    anchors.fill: parent
                    active: (window.activeRootNav === 0 && window.activeSection === 8) || (systemAppsSectionLoader.status === Loader.Ready)
                    visible: window.activeSection === 8
                    source: "SystemAppsSection.qml"
                }

                } // End of hyprContentArea

                Process {
                    id: setSddmThemeProc
                    command: ["python3", window.homeDir + "/.hyprconf/hypr/scripts/py/hypr-settings-backend.py", "set-sddm-theme", "SilentSDDM"]
                    onExited: function() {
                        backendGetProc.running = true
                    }
                }

                Process {
                    id: reloadProc
                    command: ["hyprctl", "reload"]
                }

                // =============================================================
                // ROOT NAV 1: DYNAMIC ISLAND & AUDIO VISUALIZER
                // =============================================================
                Loader {
                    id: islandSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 1 || _latched
                    visible: window.activeRootNav === 1
                    source: "IslandSection.qml"
                }

                // =============================================================
                // ROOT NAV 2: DESKTOP WIDGETS & LIVE DRAG/DROP CANVAS
                // =============================================================
                Loader {
                    id: widgetsSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 2 || _latched
                    visible: window.activeRootNav === 2
                    source: "WidgetsSection.qml"
                }

                // =============================================================
                // ROOT NAV 3: LIVE WEATHER & GENERATIVE ATMOSPHERE (STANDALONE)
                // =============================================================
                Loader {
                    id: weatherSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 3 || _latched
                    visible: window.activeRootNav === 3
                    source: "WeatherSection.qml"
                }

                // =============================================================
                // ROOT NAV 4: LOCKSCREEN & LIVE CANVAS (The WYSIWYG Editor!)
                // =============================================================
                Loader {
                    id: lockscreenSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 4 || _latched
                    visible: window.activeRootNav === 4
                    source: "LockscreenSection.qml"
                }

                // =============================================================
                // ROOT NAV 5: APPLICATION DOCK STUDIO
                // =============================================================
                Loader {
                    id: dockSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 5 || _latched
                    visible: window.activeRootNav === 5
                    source: "DockSection.qml"
                }

                // =============================================================
                // ROOT NAV 6: TOP BAR STUDIO
                // =============================================================
                Loader {
                    id: barSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 6 || _latched
                    visible: window.activeRootNav === 6
                    source: "BarSection.qml"
                }

                // =============================================================
                // ROOT NAV 7: UPDATES & RELEASES STUDIO
                // =============================================================
                Loader {
                    id: updateSectionLoader
                    anchors.fill: parent
                    active: window.activeRootNav === 7 || (updateSectionLoader.status === Loader.Ready)
                    visible: window.activeRootNav === 7
                    source: "UpdateSection.qml"
                }

                // =============================================================
                // ROOT NAV 8: PLUGINS & EXTENSIONS STUDIO
                // =============================================================
                Loader {
                    id: pluginsSectionLoader
                    anchors.fill: parent
                    active: window.activeRootNav === 8 || (pluginsSectionLoader.status === Loader.Ready)
                    visible: window.activeRootNav === 8
                    source: "PluginsSection.qml"
                }

                // =============================================================
                // ROOT NAV 9: FASTFETCH STUDIO
                // =============================================================
                Loader {
                    id: fastfetchSectionLoader
                    anchors.fill: parent
                    property bool _latched: false
                    onLoaded: _latched = true
                    active: window.activeRootNav === 9 || _latched
                    visible: window.activeRootNav === 9
                    source: "FastfetchSection.qml"
                }
            }
        }

        // ── SAVE TOAST NOTIFICATION ──────────────────────────────────────────
        Rectangle {
            id: toastPill
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            anchors.horizontalCenter: parent.horizontalCenter
            height: 36
            width: toastRow.implicitWidth + 24
            radius: 18
            color: Theme.alpha(Theme.surface, 0.95)
            border.width: 1
            border.color: Theme.accent
            visible: window.showSaveToast
            opacity: window.showSaveToast ? 1.0 : 0.0

            Behavior on opacity { NumberAnimation { duration: 200 } }

            Row {
                id: toastRow
                anchors.centerIn: parent
                spacing: 8
                Image {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14; height: 14
                    source: window.checkSvg
                    sourceSize: Qt.size(28, 28)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: window.toastMessage
                    color: Theme.foreground
                    font.family: "Outfit"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}