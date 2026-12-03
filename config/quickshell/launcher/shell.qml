//@ pragma Env QS_NO_RELOAD_POPUP=1
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import "."

PanelWindow {
    id: root

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    onClosed: Qt.quit()

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "quickshell-launcher"

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    readonly property string configPath: homeDir + "/.local/share/hyprconf/launcher.json"
    property real wallpaperTimestamp: Date.now()
    readonly property string quadWallPath: "file://" + homeDir + "/.hyprconf/hypr/.cache/wall.quad?t=" + root.wallpaperTimestamp
    readonly property string fallbackWallPath: "file://" + homeDir + "/.hyprconf/hypr/.cache/current_wallpaper.png?t=" + root.wallpaperTimestamp

    // Active Theme: "style-1", "style-2", or "spotlight"
    property string currentTheme: {
        var envTheme = Quickshell.env("QS_LAUNCHER_THEME")
        return (envTheme && envTheme.length > 0) ? envTheme : "style-1"
    }

    // Bar configuration detection (Frames vs Capsule mode)
    property bool hasScreenFrame: {
        var e = Quickshell.env("QS_LAUNCHER_HAS_FRAME")
        if (e === "1") return true
        if (e === "0") return false
        return false
    }
    property int frameThickness: {
        var ft = parseInt(Quickshell.env("QS_LAUNCHER_FRAME_THICKNESS"))
        return (!isNaN(ft) && ft > 0) ? ft : 8
    }
    readonly property real barOpacity: Theme.hyprOpacity
    property string barCapsuleStyle: "islands"

    readonly property bool isBottomAttached: (root.currentTheme === "spotlight" || root.currentTheme === "style-3") && root.hasScreenFrame

    Process {
        id: barConfigReader
        command: ["sh", "-c", "cat " + root.homeDir + "/.local/share/hyprconf/bar.json 2>/dev/null || cat " + root.homeDir + "/.hyprconf/quickshell/bar/config.json 2>/dev/null || echo '{}'"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0) return
                try {
                    var b = JSON.parse(text.trim())
                    root.barCapsuleStyle = b.capsule_style || "islands"
                    root.hasScreenFrame = (b.capsule_style === "glass" || !!b.screen_frame)
                    if (b.frame_thickness !== undefined) root.frameThickness = parseInt(b.frame_thickness, 10) || 8
                } catch(e) {}
            }
        }
    }

    // Model and filtering state
    property var allApps: []
    property var filteredApps: []
    property string activeCategory: "All"
    property int selectedIndex: 0
    property string searchQuery: ""

    // Read active launcher theme from config.json
    Process {
        id: configReader
        command: ["cat", root.configPath]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(text.trim())
                        var envTheme = Quickshell.env("QS_LAUNCHER_THEME")
                        if (!envTheme && parsed.theme) {
                            root.currentTheme = parsed.theme
                        }
                    } catch(e) {}
                }
            }
        }
    }

    // SVG icon helpers
    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>')
    readonly property string closeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"></line><line x1="6" y1="6" x2="18" y2="18"></line></svg>')
    readonly property string clearSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.muted + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="6" x2="6" y2="18"></line><line x1="6" y1="6" x2="18" y2="18"></line></svg>')
    readonly property string defaultAppSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect><circle cx="8.5" cy="8.5" r="1.5"></circle><polyline points="21 15 16 10 5 21"></polyline></svg>')
    readonly property string enterKeySvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="9 10 4 15 9 20"></polyline><path d="M20 4v7a4 4 0 0 1-4 4H4"></path></svg>')
    readonly property string paletteSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="13.5" cy="6.5" r=".5" fill="' + Theme.foreground + '"/><circle cx="17.5" cy="10.5" r=".5" fill="' + Theme.foreground + '"/><circle cx="8.5" cy="7.5" r=".5" fill="' + Theme.foreground + '"/><circle cx="6.5" cy="12.5" r=".5" fill="' + Theme.foreground + '"/><path d="M12 2C6.5 2 2 6.5 2 12s4.5 10 10 10c.926 0 1.648-.746 1.648-1.688 0-.437-.18-.835-.437-1.125-.29-.289-.438-.652-.438-1.125a1.64 1.64 0 0 1 1.668-1.668h1.996c3.051 0 5.555-2.503 5.555-5.554C21.965 6.012 17.461 2 12 2z"/></svg>')
    readonly property string windowSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"/><line x1="3" y1="9" x2="21" y2="9"/><line x1="9" y1="21" x2="9" y2="9"/></svg>')

    // Filter applications based on search text and active category
    function updateFilteredApps() {
        var q = searchQuery.toLowerCase().trim()
        var cat = activeCategory

        // Empty search: filter strictly by category if active, else return all
        if (q.length === 0) {
            if (cat === "All") {
                filteredApps = allApps
            } else {
                var catOnly = []
                for (var i = 0; i < allApps.length; i++) {
                    var a = allApps[i]
                    var categories = a.categories || []
                    var matched = false
                    for (var c = 0; c < categories.length; c++) {
                        var curCat = categories[c].toLowerCase()
                        if (cat === "Internet" && (curCat.indexOf("network") !== -1 || curCat.indexOf("web") !== -1 || curCat.indexOf("browser") !== -1)) {
                            matched = true; break
                        } else if (cat === "Development" && (curCat.indexOf("development") !== -1 || curCat.indexOf("ide") !== -1 || curCat.indexOf("programming") !== -1)) {
                            matched = true; break
                        } else if (cat === "Media" && (curCat.indexOf("audio") !== -1 || curCat.indexOf("video") !== -1 || curCat.indexOf("graphics") !== -1 || curCat.indexOf("media") !== -1)) {
                            matched = true; break
                        } else if (cat === "System" && (curCat.indexOf("system") !== -1 || curCat.indexOf("utility") !== -1 || curCat.indexOf("settings") !== -1)) {
                            matched = true; break
                        }
                    }
                    if (matched) catOnly.push(a)
                }
                filteredApps = catOnly
            }
            selectedIndex = 0
            return
        }

        // Multi-token and fuzzy-boundary scoring search
        var tokens = q.split(/\s+/).filter(function(t) { return t.length > 0 })
        var scored = []

        for (var i = 0; i < allApps.length; i++) {
            var app = allApps[i]

            // Category filter if in Categories view
            if (cat !== "All") {
                var categories = app.categories || []
                var catMatched = false
                for (var c = 0; c < categories.length; c++) {
                    var curCat = categories[c].toLowerCase()
                    if (cat === "Internet" && (curCat.indexOf("network") !== -1 || curCat.indexOf("web") !== -1 || curCat.indexOf("browser") !== -1)) {
                        catMatched = true; break
                    } else if (cat === "Development" && (curCat.indexOf("development") !== -1 || curCat.indexOf("ide") !== -1 || curCat.indexOf("programming") !== -1)) {
                        catMatched = true; break
                    } else if (cat === "Media" && (curCat.indexOf("audio") !== -1 || curCat.indexOf("video") !== -1 || curCat.indexOf("graphics") !== -1 || curCat.indexOf("media") !== -1)) {
                        catMatched = true; break
                    } else if (cat === "System" && (curCat.indexOf("system") !== -1 || curCat.indexOf("utility") !== -1 || curCat.indexOf("settings") !== -1)) {
                        catMatched = true; break
                    }
                }
                if (!catMatched) continue
            }

            var name = (app.name || "").toLowerCase()
            var cmd = (app.exec || "").toLowerCase()
            var id = (app.id || "").toLowerCase()
            var gen = (app.generic_name || "").toLowerCase()
            var comment = (app.comment || "").toLowerCase()
            var cats = (app.categories ? app.categories.join(" ").toLowerCase() : "")
            var fullBlob = name + " " + gen + " " + cmd + " " + id + " " + comment + " " + cats

            // All tokens must match somewhere
            var allTokensMatch = true
            for (var t = 0; t < tokens.length; t++) {
                if (fullBlob.indexOf(tokens[t]) === -1) {
                    allTokensMatch = false
                    break
                }
            }
            if (!allTokensMatch) continue

            // Compute relevance score
            var score = 0

            // 1. Exact matches (Highest priority)
            if (name === q) {
                score += 20000
            } else if (id === q || id === (q + ".desktop")) {
                score += 16000
            } else if (cmd === q || cmd.startsWith(q + " ")) {
                score += 14000
            }

            // 2. Full query prefix or word boundary in Name
            if (name.startsWith(q)) {
                score += 10000
            } else if (name.indexOf(" " + q) !== -1 || name.indexOf("-" + q) !== -1) {
                score += 7000
            } else if (name.indexOf(q) !== -1) {
                score += 4500
            }

            // 3. Exec / Binary match
            if (cmd.startsWith(q)) {
                score += 6000
            } else if (cmd.indexOf(" " + q) !== -1 || cmd.indexOf("/" + q) !== -1) {
                score += 4000
            } else if (cmd.indexOf(q) !== -1) {
                score += 2000
            }

            // 4. App ID match
            if (id.startsWith(q)) {
                score += 5000
            } else if (id.indexOf(q) !== -1) {
                score += 2500
            }

            // 5. Generic Name & Comment
            if (gen === q || gen.startsWith(q)) {
                score += 3500
            } else if (gen.indexOf(q) !== -1) {
                score += 1800
            }
            if (comment.indexOf(q) !== -1) {
                score += 600
            }

            // 6. Token matching scores
            for (var t = 0; t < tokens.length; t++) {
                var tok = tokens[t]
                if (name.startsWith(tok)) score += 1500
                else if (name.indexOf(" " + tok) !== -1 || name.indexOf("-" + tok) !== -1) score += 1000
                else if (name.indexOf(tok) !== -1) score += 600

                if (cmd.startsWith(tok) || cmd.indexOf("/" + tok) !== -1) score += 800
                else if (cmd.indexOf(tok) !== -1) score += 300

                if (gen.indexOf(tok) !== -1) score += 400
            }

            // 7. Shorter name bonus to favor direct application over helpers
            var lengthPenalty = Math.min(name.length, 50) * 4
            score -= lengthPenalty

            scored.push({ app: app, score: score })
        }

        // Sort descending by score, tiebreak with name
        scored.sort(function(a, b) {
            if (b.score !== a.score) return b.score - a.score
            return a.app.name.localeCompare(b.app.name)
        })

        var res = []
        for (var s = 0; s < scored.length; s++) {
            res.push(scored[s].app)
        }

        filteredApps = res
        selectedIndex = 0
    }

    // Launch application and exit cleanly
    property bool isLaunching: false

    Process {
        id: execProc
        onExited: {
            if (root.isLaunching) Qt.quit()
        }
    }

    Timer {
        id: quitTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (root.isLaunching) Qt.quit()
        }
    }

    function launchApp(app) {
        if (!app) return
        root.isLaunching = true
        var script = homeDir + "/.hyprconf/hypr/scripts/sh/launch-app.sh"
        Quickshell.execDetached([script, app.id || "", app.exec || ""])
        root.visible = false
        Qt.quit()
    }

    function launchCurrent() {
        if (filteredApps && filteredApps.length > 0 && selectedIndex >= 0 && selectedIndex < filteredApps.length) {
            launchApp(filteredApps[selectedIndex])
        }
    }

    function openThemeSwitcher() {
        Quickshell.execDetached([homeDir + "/.hyprconf/hypr/scripts/sh/qs-launcher-theme.sh"])
        root.visible = false
        Qt.quit()
    }

    // Load applications index
    Process {
        id: indexerProc
        command: [homeDir + "/.hyprconf/hypr/scripts/py/app-launcher-index.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(text)
                        root.allApps = parsed
                        root.updateFilteredApps()
                    } catch(e) {
                        console.log("[launcher] Failed to parse apps JSON:", e)
                    }
                }
            }
        }
    }

    // ── BUBBLY OPENING / CLOSING ANIMATIONS (Caelestia Damped Spring) ─────────
    property real animScale: root.isBottomAttached ? 1.0 : 0.84
    property real animOpacity: 0.0
    property real animTranslateY: 0
    property real attachedReveal: 0.0
    property bool isOpen: false
    property bool isExiting: false

    Timer {
        id: startOpenTimer
        interval: 35
        repeat: false
        onTriggered: {
            if (!root.isExiting) {
                root.isOpen = true
            }
        }
    }

    Item {
        id: animDriver
        visible: false
        width: 0
        height: 0

        states: [
            State {
                name: "shown"
                when: root.isOpen && !root.isExiting
                PropertyChanges {
                    target: root
                    animScale: 1.0
                    attachedReveal: 1.0
                    animOpacity: 1.0
                }
            }
        ]

        transitions: [
            Transition {
                to: "shown"
                ParallelAnimation {
                    SpringAnimation {
                        target: root
                        property: "animScale"
                        spring: 5.4
                        damping: 0.27
                        epsilon: 0.003
                    }
                    SpringAnimation {
                        target: root
                        property: "attachedReveal"
                        spring: 5.6
                        damping: 0.26
                        epsilon: 0.003
                    }
                    NumberAnimation {
                        target: root
                        property: "animOpacity"
                        duration: 160
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [ 0.34, 0.80, 0.34, 1.0, 1, 1 ]
                    }
                }
            },
            Transition {
                from: "shown"
                to: ""
                SequentialAnimation {
                    ParallelAnimation {
                        NumberAnimation {
                            target: root
                            property: "animScale"
                            duration: root.isBottomAttached ? 1 : 170
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                        }
                        NumberAnimation {
                            target: root
                            property: "attachedReveal"
                            duration: root.isBottomAttached ? 165 : 1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                        }
                        NumberAnimation {
                            target: root
                            property: "animOpacity"
                            duration: 150
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: [ 0.30, 0.00, 0.80, 0.15, 1, 1 ]
                        }
                    }
                    ScriptAction {
                        script: {
                            if (root.isExiting) Qt.quit()
                        }
                    }
                }
            }
        ]
    }

    Timer {
        id: closeSafetyTimer
        interval: 230
        repeat: false
        onTriggered: if (root.isExiting) Qt.quit()
    }

    function requestClose() {
        if (root.isExiting || root.isLaunching) return
        startOpenTimer.stop()
        if (!root.isOpen) {
            root.isExiting = true
            Qt.quit()
            return
        }
        root.isExiting = true
        root.isOpen = false
        closeSafetyTimer.restart()
    }

    signal closeRequested()
    onCloseRequested: root.requestClose()

    IpcHandler {
        target: "launcher"
        function close() {
            root.requestClose()
        }
        function toggle() {
            root.requestClose()
        }
    }

    // Global keyboard navigation handled by style components via Keys.onEscapePressed

    // Transparent click-outside-to-dismiss area (unblurred desktop)
    MouseArea {
        anchors.fill: parent
        onPressed: root.requestClose()
    }

    function focusLauncher() {
        if (themeLoader.item && typeof themeLoader.item.focusInput === "function") {
            themeLoader.item.focusInput()
        }
    }

    Timer {
        id: standaloneFocusTimer
        interval: 80
        running: true
        repeat: false
        onTriggered: root.focusLauncher()
    }

    Timer {
        id: standaloneFocusTimer2
        interval: 180
        running: true
        repeat: false
        onTriggered: root.focusLauncher()
    }

    // ── Dynamic Launcher Theme Loader & Bubbly Animations ────────────────────
    Loader {
        id: themeLoader
        focus: true
        width: item ? (item.implicitWidth > 0 ? item.implicitWidth : item.width) : (root.currentTheme === "spotlight" ? 680 : (root.currentTheme === "style-2" ? 820 : 880))
        height: item ? (item.implicitHeight > 0 ? item.implicitHeight : item.height) : (root.currentTheme === "spotlight" ? 560 : (root.currentTheme === "style-2" ? 560 : 420))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: root.isBottomAttached ? undefined : parent.verticalCenter
        anchors.bottom: root.isBottomAttached ? parent.bottom : undefined
        anchors.bottomMargin: root.isBottomAttached ? (root.barOpacity >= 0.99 ? (root.frameThickness - 1) : root.frameThickness) : 0

        scale: root.animScale
        opacity: root.animOpacity
        transformOrigin: root.isBottomAttached ? Item.Bottom : Item.Center
        sourceComponent: {
            if (root.currentTheme === "spotlight" || root.currentTheme === "style-3") return spotlightComponent
            if (root.currentTheme === "style-2") return style2Component
            return style1Component
        }
        onLoaded: {
            startOpenTimer.restart()
            if (item && item.focusInput) {
                item.focusInput()
            }
        }
    }

    Component {
        id: spotlightComponent
        Spotlight {
            rootWindow: root
        }
    }

    Component {
        id: style1Component
        Style1 {
            rootWindow: root
        }
    }

    Component {
        id: style2Component
        Style2 {
            rootWindow: root
        }
    }
}
