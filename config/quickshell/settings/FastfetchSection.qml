import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import "."

Item {
    id: ffRoot
    anchors.fill: parent

    readonly property string homeDir: (typeof window !== "undefined" && window.homeDir)
        ? window.homeDir
        : (Quickshell.env("HOME") || ("/home/" + (Quickshell.env("USER") || "")))
    readonly property string backendScript: ffRoot.homeDir + "/.hyprconf/hypr/scripts/py/fastfetch-studio.py"

    // Library state
    property int leftTab: 0           // 0: Presets, 1: Images, 2: ASCII
    property int editorTab: 0         // 0: Visual Builder, 1: Raw JSONC, 2: ASCII Editor
    property bool previewCollapsed: false
    property string presetFilter: ""

    property string activePresetName: ""
    property string selectedPresetName: ""
    property var presetsList: []
    property var imagesList: []
    property var asciiList: []

    // Current preset editing state
    property bool presetLocked: false
    property bool presetValid: true
    property string jsonError: ""
    property string rawJsoncText: ""
    property var parsedObj: ({})
    property bool isDirty: false
    property bool _syncingText: false

    // ASCII editing state
    property string selectedAsciiName: ""
    property string asciiEditorText: ""
    property bool asciiDirty: false
    property bool _syncingAscii: false

    // Inline create / rename popups
    property string modalMode: "" // "", "new_preset", "dup_preset", "rename_preset", "new_ascii"
    property string modalInputText: ""
    property string confirmDeletePreset: ""

    // Preview data
    property string previewLogoMode: "distro"
    property string previewImageUrl: ""
    property string previewAsciiHtml: ""
    property string previewModulesHtml: ""
    property bool isPreviewLoading: false

    // Status feedback
    property string statusBanner: ""
    property bool statusIsError: false

    function showStatus(msg, isErr) {
        statusBanner = msg
        statusIsError = Boolean(isErr)
        statusClearTimer.restart()
    }

    Timer {
        id: statusClearTimer
        interval: 4000
        repeat: false
        onTriggered: ffRoot.statusBanner = ""
    }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string plusSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.on_primary + '" stroke-width="2.4" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>')
    readonly property string copySvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/></svg>')
    readonly property string trashSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.error + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 2v6h-6"/><path d="M3 12a9 9 0 0 1 15-6.7L21 8"/><path d="M3 22v-6h6"/><path d="M21 12a9 9 0 0 1-15 6.7L3 16"/></svg>')
    readonly property string terminalSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="4 17 10 11 4 5"/><line x1="12" y1="19" x2="20" y2="19"/></svg>')
    readonly property string lockSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/></svg>')
    readonly property string editSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>')
    readonly property string checkSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.on_primary + '" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>')
    readonly property string uploadSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.on_primary + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="17 8 12 3 7 8"/><line x1="12" y1="3" x2="12" y2="15"/></svg>')
    readonly property string searchSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.alpha(Theme.foreground, 0.55) + '" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>')

    // ── Backend Process Runners ─────────────────────────────────────────────
    Process {
        id: stateProc
        command: ["python3", ffRoot.backendScript, "state"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || !text.trim()) return
                try {
                    var d = JSON.parse(text.trim())
                    ffRoot.activePresetName = d.active || ""
                    ffRoot.presetsList = d.presets || []
                    ffRoot.imagesList = d.images || []
                    ffRoot.asciiList = d.ascii || []

                    if (!ffRoot.selectedPresetName && ffRoot.activePresetName) {
                        ffRoot.loadPreset(ffRoot.activePresetName)
                    } else if (!ffRoot.selectedPresetName && ffRoot.presetsList.length > 0) {
                        ffRoot.loadPreset(ffRoot.presetsList[0].name)
                    }
                    if (!ffRoot.selectedAsciiName && ffRoot.asciiList.length > 0) {
                        ffRoot.loadAsciiFile(ffRoot.asciiList[0].name)
                    }
                } catch(e) {
                    ffRoot.showStatus("Failed to load fastfetch state: " + e, true)
                }
            }
        }
    }

    Process {
        id: loadPresetProc
        property string targetName: ""
        command: ["python3", ffRoot.backendScript, "get-preset", targetName]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || !text.trim()) return
                try {
                    var d = JSON.parse(text.trim())
                    if (!d.ok) {
                        ffRoot.showStatus(d.error || "Failed to read preset", true)
                        return
                    }
                    ffRoot.selectedPresetName = d.name
                    ffRoot.presetLocked = Boolean(d.locked)
                    ffRoot.presetValid = Boolean(d.valid)
                    ffRoot.jsonError = d.error || ""
                    ffRoot._syncingText = true
                    ffRoot.rawJsoncText = d.raw || ""
                    ffRoot._syncingText = false
                    ffRoot.parsedObj = d.parsed || ({})
                    ffRoot.isDirty = false
                    ffRoot.confirmDeletePreset = ""
                    ffRoot.refreshPreview()
                } catch(e) {
                    ffRoot.showStatus("Parse error loading preset", true)
                }
            }
        }
    }

    Process {
        id: previewProc
        property string targetName: ""
        running: false
        onExited: {
            ffRoot.isPreviewLoading = false
            if (ffRoot._previewPending) {
                ffRoot._previewPending = false
                ffRoot.refreshPreview()
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                ffRoot.isPreviewLoading = false
                if (!text || !text.trim()) return
                try {
                    var d = JSON.parse(text.trim())
                    if (d.ok) {
                        ffRoot.presetValid = (d.valid !== false)
                        ffRoot.jsonError = d.error || ""
                        if (!d.keep_previous) {
                            if (ffRoot.editorTab === 1 && d.parsed) {
                                ffRoot.parsedObj = d.parsed
                            }
                            ffRoot.previewLogoMode = d.logo_mode || "distro"
                            ffRoot.previewImageUrl = d.image_url || ""
                            ffRoot.previewAsciiHtml = d.ascii_html || ""
                            ffRoot.previewModulesHtml = d.modules_html || ""
                        }
                    }
                } catch(e) {}
            }
        }
    }

    property bool _previewPending: false

    Timer {
        id: previewDebounceTimer
        interval: 150
        repeat: false
        onTriggered: ffRoot.refreshPreview()
    }

    function scheduleDraftPreview() {
        previewDebounceTimer.restart()
    }

    Process {
        id: actionProc
        property string actionKind: ""
        property string followUpPreset: ""
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || !text.trim()) return
                try {
                    var d = JSON.parse(text.trim())
                    if (d.ok === false) {
                        ffRoot.showStatus(d.error || "Operation failed", true)
                        return
                    }
                    if (actionProc.actionKind === "save-preset") {
                        ffRoot.isDirty = false
                        ffRoot.presetLocked = true
                        ffRoot.presetValid = true
                        ffRoot.jsonError = ""
                        if (d.parsed) ffRoot.parsedObj = d.parsed
                        ffRoot.showStatus("Saved & protected from wallpaper resets", false)
                        ffRoot.refreshState()
                        ffRoot.refreshPreview()
                    } else if (actionProc.actionKind === "activate") {
                        ffRoot.activePresetName = d.active || ""
                        ffRoot.showStatus("Activated preset: " + ffRoot.activePresetName, false)
                        ffRoot.refreshState()
                    } else if (actionProc.actionKind === "create-preset" || actionProc.actionKind === "rename-preset") {
                        var target = d.name || ""
                        ffRoot.modalMode = ""
                        ffRoot.modalInputText = ""
                        ffRoot.showStatus("Ready: " + target, false)
                        ffRoot.refreshState()
                        if (target) ffRoot.loadPreset(target)
                    } else if (actionProc.actionKind === "delete-preset") {
                        ffRoot.confirmDeletePreset = ""
                        ffRoot.selectedPresetName = ""
                        ffRoot.showStatus("Preset deleted", false)
                        ffRoot.refreshState()
                    } else if (actionProc.actionKind === "set-lock") {
                        ffRoot.presetLocked = Boolean(d.locked)
                        ffRoot.showStatus(ffRoot.presetLocked ? "Preset protected from wallpaper sync" : "Preset unlocked for wallpaper sync", false)
                        ffRoot.refreshState()
                    } else if (actionProc.actionKind === "import-image") {
                        ffRoot.showStatus("Imported image: " + (d.name || ""), false)
                        ffRoot.leftTab = 1
                        ffRoot.refreshState()
                    } else if (actionProc.actionKind === "delete-image") {
                        ffRoot.showStatus("Removed image: " + (d.deleted || ""), false)
                        ffRoot.refreshState()
                    } else if (actionProc.actionKind === "save-ascii") {
                        ffRoot.asciiDirty = false
                        ffRoot.showStatus("Saved ASCII art: " + (d.name || ""), false)
                        ffRoot.refreshState()
                        ffRoot.refreshPreview()
                    } else if (actionProc.actionKind === "create-ascii") {
                        var aname = d.name || ""
                        ffRoot.modalMode = ""
                        ffRoot.modalInputText = ""
                        ffRoot.refreshState()
                        if (aname) {
                            ffRoot.loadAsciiFile(aname)
                            ffRoot.editorTab = 2
                        }
                    } else if (actionProc.actionKind === "delete-ascii") {
                        if (ffRoot.selectedAsciiName === d.deleted) {
                            ffRoot.selectedAsciiName = ""
                            ffRoot.asciiEditorText = ""
                        }
                        ffRoot.showStatus("Deleted ASCII art: " + (d.deleted || ""), false)
                        ffRoot.refreshState()
                    }
                } catch(e) {
                    ffRoot.showStatus("Error: " + e, true)
                }
            }
        }
    }

    Process {
        id: loadAsciiProc
        property string targetName: ""
        command: ["python3", ffRoot.backendScript, "get-ascii", targetName]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || !text.trim()) return
                try {
                    var d = JSON.parse(text.trim())
                    if (d.ok) {
                        ffRoot.selectedAsciiName = d.name
                        ffRoot._syncingAscii = true
                        ffRoot.asciiEditorText = d.content || ""
                        ffRoot._syncingAscii = false
                        ffRoot.asciiDirty = false
                    }
                } catch(e) {}
            }
        }
    }

    FileDialog {
        id: imageFileDialog
        title: "Import Fastfetch Logo Image"
        nameFilters: ["Image files (*.png *.jpg *.jpeg *.webp *.bmp *.svg *.ico *.icon)", "All files (*)"]
        onAccepted: {
            if (selectedFile) {
                ffRoot.importImageUrl(selectedFile.toString())
            }
        }
    }

    function refreshState() {
        if (!stateProc.running) stateProc.running = true
    }

    function loadPreset(name) {
        if (!name || loadPresetProc.running) return
        loadPresetProc.targetName = name
        loadPresetProc.running = true
    }

    function loadAsciiFile(name) {
        if (!name || loadAsciiProc.running) return
        loadAsciiProc.targetName = name
        loadAsciiProc.running = true
    }

    function refreshPreview() {
        if (!ffRoot.selectedPresetName) return
        if (previewProc.running) {
            ffRoot._previewPending = true
            return
        }
        ffRoot.isPreviewLoading = true
        var args = ["python3", ffRoot.backendScript, "preview", ffRoot.selectedPresetName]
        if (ffRoot.rawJsoncText && ffRoot.rawJsoncText.length > 0) {
            args.push("--content")
            args.push(ffRoot.rawJsoncText)
        }
        if (ffRoot.selectedAsciiName && ffRoot.asciiDirty) {
            args.push("--ascii")
            args.push(ffRoot.selectedAsciiName)
            args.push(ffRoot.asciiEditorText)
        }
        previewProc.command = args
        previewProc.running = true
    }

    function saveCurrentPreset() {
        if (!ffRoot.selectedPresetName || actionProc.running) return
        actionProc.actionKind = "save-preset"
        actionProc.command = ["python3", ffRoot.backendScript, "save-preset", ffRoot.selectedPresetName, "--content", ffRoot.rawJsoncText]
        actionProc.running = true
    }

    function activatePreset(name) {
        if (!name || actionProc.running) return
        actionProc.actionKind = "activate"
        actionProc.command = ["python3", ffRoot.backendScript, "activate", name]
        actionProc.running = true
    }

    function togglePresetLock(locked) {
        if (!ffRoot.selectedPresetName || actionProc.running) return
        actionProc.actionKind = "set-lock"
        actionProc.command = ["python3", ffRoot.backendScript, "set-lock", ffRoot.selectedPresetName, locked ? "true" : "false"]
        actionProc.running = true
    }

    function importImageUrl(urlOrPath) {
        if (!urlOrPath || actionProc.running) return
        actionProc.actionKind = "import-image"
        actionProc.command = ["python3", ffRoot.backendScript, "import-image", urlOrPath]
        actionProc.running = true
    }

    function saveCurrentAscii() {
        if (!ffRoot.selectedAsciiName || actionProc.running) return
        actionProc.actionKind = "save-ascii"
        actionProc.command = ["python3", ffRoot.backendScript, "save-ascii", ffRoot.selectedAsciiName, "--content", ffRoot.asciiEditorText]
        actionProc.running = true
    }

    function commitParsedUpdate(newObj) {
        ffRoot.parsedObj = newObj
        ffRoot._syncingText = true
        ffRoot.rawJsoncText = JSON.stringify(newObj, null, 4)
        ffRoot._syncingText = false
        ffRoot.presetValid = true
        ffRoot.jsonError = ""
        ffRoot.isDirty = true
        ffRoot.scheduleDraftPreview()
    }

    function getLogoMode() {
        if (!ffRoot.parsedObj || typeof ffRoot.parsedObj !== "object") return "distro"
        var logo = ffRoot.parsedObj.logo
        if (logo && typeof logo === "object") {
            if (logo.type === "none") return "none"
            var src = String(logo.source || "")
            if (src.indexOf("/fastfetch/images/") !== -1 || /\.(png|jpg|jpeg|webp|gif|bmp|svg|ico|icon)$/i.test(src)) return "image"
            if (src.indexOf("/fastfetch/ascii/") !== -1) return "ascii"
            return "distro"
        }
        return "distro"
    }

    function getLogoObj() {
        var base = Object.assign({}, ffRoot.parsedObj || {})
        var logo = (base.logo && typeof base.logo === "object") ? Object.assign({}, base.logo) : {}
        return { base: base, logo: logo }
    }

    function setLogoField(field, val) {
        var pair = getLogoObj()
        pair.logo[field] = val
        pair.base.logo = pair.logo
        commitParsedUpdate(pair.base)
    }

    function setLogoPadding(side, val) {
        var pair = getLogoObj()
        var pad = (pair.logo.padding && typeof pair.logo.padding === "object") ? Object.assign({}, pair.logo.padding) : {}
        pad[side] = val
        pair.logo.padding = pad
        pair.base.logo = pair.logo
        commitParsedUpdate(pair.base)
    }

    function applyImageToPreset(imgFilename) {
        if (!ffRoot.selectedPresetName) return
        var pair = getLogoObj()
        pair.logo.source = "~/.local/share/fastfetch/images/" + imgFilename
        if (!pair.logo.type || pair.logo.type === "none" || pair.logo.type === "file" || pair.logo.type === "auto") {
            pair.logo.type = "kitty"
        }
        if (pair.logo.height === undefined) pair.logo.height = 12
        pair.base.logo = pair.logo
        commitParsedUpdate(pair.base)
        ffRoot.saveCurrentPreset()
    }

    function applyAsciiToPreset(asciiFilename) {
        if (!ffRoot.selectedPresetName) return
        var pair = getLogoObj()
        pair.logo.source = "~/.local/share/fastfetch/ascii/" + asciiFilename
        if (pair.logo.type === "kitty" || pair.logo.type === "kitty-direct" || pair.logo.type === "none") {
            pair.logo.type = "auto"
        }
        pair.base.logo = pair.logo
        commitParsedUpdate(pair.base)
        ffRoot.saveCurrentPreset()
    }

    function setDisplayField(field, val) {
        var base = Object.assign({}, ffRoot.parsedObj || {})
        var disp = (base.display && typeof base.display === "object") ? Object.assign({}, base.display) : {}
        disp[field] = val
        base.display = disp
        commitParsedUpdate(base)
    }

    function getModulesArray() {
        if (ffRoot.parsedObj && Array.isArray(ffRoot.parsedObj.modules)) return ffRoot.parsedObj.modules
        return []
    }

    function updateModuleAt(idx, updaterFn) {
        var base = Object.assign({}, ffRoot.parsedObj || {})
        var mods = Array.isArray(base.modules) ? base.modules.slice(0) : []
        if (idx < 0 || idx >= mods.length) return
        var cur = mods[idx]
        var obj = (typeof cur === "string") ? { type: cur } : Object.assign({}, cur)
        mods[idx] = updaterFn(obj)
        base.modules = mods
        commitParsedUpdate(base)
    }

    function moveModule(idx, delta) {
        var base = Object.assign({}, ffRoot.parsedObj || {})
        var mods = Array.isArray(base.modules) ? base.modules.slice(0) : []
        var target = idx + delta
        if (target < 0 || target >= mods.length) return
        var tmp = mods[idx]
        mods[idx] = mods[target]
        mods[target] = tmp
        base.modules = mods
        commitParsedUpdate(base)
    }

    function removeModule(idx) {
        var base = Object.assign({}, ffRoot.parsedObj || {})
        var mods = Array.isArray(base.modules) ? base.modules.slice(0) : []
        mods.splice(idx, 1)
        base.modules = mods
        commitParsedUpdate(base)
    }

    function addModule(modType) {
        var base = Object.assign({}, ffRoot.parsedObj || {})
        var mods = Array.isArray(base.modules) ? base.modules.slice(0) : []
        if (modType === "break" || modType === "separator" || modType === "title" || modType === "colors") {
            mods.push(modType)
        } else if (modType === "custom") {
            mods.push({ type: "custom", format: "────────────────────────" })
        } else {
            mods.push({ type: modType, key: modType.charAt(0).toUpperCase() + modType.slice(1) })
        }
        base.modules = mods
        commitParsedUpdate(base)
    }

    readonly property var availableModuleTypes: [
        "title", "os", "kernel", "uptime", "packages", "shell", "terminal",
        "terminalfont", "wm", "de", "cpu", "gpu", "memory", "disk", "display",
        "battery", "host", "localip", "media", "player", "custom", "break", "separator", "colors"
    ]

    readonly property var filteredPresets: {
        var q = ffRoot.presetFilter.trim().toLowerCase()
        if (!q) return ffRoot.presetsList
        var out = []
        for (var i = 0; i < ffRoot.presetsList.length; i++) {
            var p = ffRoot.presetsList[i]
            if (p.name.toLowerCase().indexOf(q) !== -1 || (p.logo_label && p.logo_label.toLowerCase().indexOf(q) !== -1)) {
                out.push(p)
            }
        }
        return out
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 2
        spacing: 14

        // ═════════════════════════════════════════════════════════════════════
        // LEFT COLUMN: PRESET, IMAGE & ASCII ASSET LIBRARY
        // ═════════════════════════════════════════════════════════════════════
        Rectangle {
            Layout.preferredWidth: 278
            Layout.fillHeight: true
            radius: 16
            color: Theme.alpha(Theme.surface, 0.42)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.18)

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10

                // Segmented Switcher: Presets | Images | ASCII
                Rectangle {
                    Layout.fillWidth: true
                    height: 34
                    radius: 10
                    color: Theme.alpha(Theme.background, 0.55)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        spacing: 3

                        Repeater {
                            model: [
                                { idx: 0, label: "Presets (" + ffRoot.presetsList.length + ")" },
                                { idx: 1, label: "Images (" + ffRoot.imagesList.length + ")" },
                                { idx: 2, label: "ASCII (" + ffRoot.asciiList.length + ")" }
                            ]
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 7
                                readonly property bool sel: ffRoot.leftTab === modelData.idx
                                color: sel ? Theme.accent : (ltMouse.containsMouse ? Theme.alpha(Theme.surface, 0.55) : "transparent")
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: sel ? Font.Bold : Font.Medium
                                    color: sel ? Theme.on_primary : Theme.alpha(Theme.foreground, 0.78)
                                }
                                MouseArea {
                                    id: ltMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ffRoot.leftTab = modelData.idx
                                }
                            }
                        }
                    }
                }

                // ── TAB 0: PRESETS LIST ──────────────────────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8
                    visible: ffRoot.leftTab === 0

                    // Filter + Create / Duplicate buttons
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Rectangle {
                            Layout.fillWidth: true
                            height: 32
                            radius: 9
                            color: Theme.alpha(Theme.background, 0.55)
                            border.width: 1
                            border.color: filterField.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 8; anchors.rightMargin: 8
                                spacing: 6
                                Image { Layout.preferredWidth: 12; Layout.preferredHeight: 12; source: ffRoot.searchSvg; sourceSize: Qt.size(24, 24) }
                                TextField {
                                    id: filterField
                                    Layout.fillWidth: true
                                    placeholderText: "Filter presets..."
                                    placeholderTextColor: Theme.alpha(Theme.foreground, 0.40)
                                    color: Theme.foreground
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    background: Item {}
                                    padding: 0
                                    onTextChanged: ffRoot.presetFilter = text
                                }
                            }
                        }

                        Rectangle {
                            width: 32; height: 32; radius: 9
                            color: Theme.accent
                            Image { anchors.centerIn: parent; width: 13; height: 13; source: ffRoot.plusSvg; sourceSize: Qt.size(26, 26) }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ffRoot.modalMode = "new_preset"
                                    ffRoot.modalInputText = "my-custom"
                                }
                            }
                        }

                        Rectangle {
                            width: 32; height: 32; radius: 9
                            color: dupBtnMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.background, 0.55)
                            border.width: 1; border.color: Theme.alpha(Theme.accent, 0.25)
                            Image { anchors.centerIn: parent; width: 13; height: 13; source: ffRoot.copySvg; sourceSize: Qt.size(26, 26) }
                            MouseArea {
                                id: dupBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ffRoot.modalMode = "dup_preset"
                                    ffRoot.modalInputText = (ffRoot.selectedPresetName || "preset") + "-copy"
                                }
                            }
                        }
                    }

                    // Preset cards list
                    ListView {
                        id: presetListView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: ffRoot.filteredPresets
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            required property var modelData
                            width: presetListView.width
                            height: 58
                            radius: 11
                            readonly property bool isSel: ffRoot.selectedPresetName === modelData.name
                            readonly property bool isAct: Boolean(modelData.active)
                            color: isSel ? Theme.alpha(Theme.accent, 0.16) : (pCardMouse.containsMouse ? Theme.alpha(Theme.surface, 0.72) : Theme.alpha(Theme.background, 0.40))
                            border.width: 1
                            border.color: isSel ? Theme.accent : (isAct ? Theme.alpha(Theme.accent, 0.42) : Theme.alpha(Theme.foreground, 0.08))

                            MouseArea {
                                id: pCardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ffRoot.loadPreset(modelData.name)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                spacing: 8

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    RowLayout {
                                        width: parent.width
                                        spacing: 5
                                        Text {
                                            text: modelData.name
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 12
                                            font.weight: isSel || isAct ? Font.Bold : Font.Medium
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                        Rectangle {
                                            visible: isAct
                                            height: 16; radius: 8
                                            implicitWidth: actTxt.implicitWidth + 10
                                            color: Theme.alpha("#10b981", 0.22)
                                            border.width: 1; border.color: "#10b981"
                                            Text { id: actTxt; anchors.centerIn: parent; text: "ACTIVE"; color: "#10b981"; font.family: "Outfit"; font.pixelSize: 8; font.weight: Font.Bold }
                                        }
                                        Image {
                                            visible: Boolean(modelData.locked)
                                            Layout.preferredWidth: 11; Layout.preferredHeight: 11
                                            source: ffRoot.lockSvg
                                            sourceSize: Qt.size(22, 22)
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        text: (modelData.logo_mode || "distro").toUpperCase() + (modelData.logo_label ? (" • " + modelData.logo_label) : "") + "  •  " + (modelData.module_count || 0) + " mod"
                                        color: Theme.alpha(Theme.foreground, 0.55)
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                    }
                                }

                                // Quick Activate Button
                                Rectangle {
                                    visible: !isAct
                                    Layout.preferredWidth: 36; Layout.preferredHeight: 24; radius: 7
                                    color: useMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.surface, 0.70)
                                    border.width: 1; border.color: Theme.alpha(Theme.accent, 0.30)
                                    Text {
                                        anchors.centerIn: parent
                                        text: "Use"
                                        font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.DemiBold
                                        color: useMouse.containsMouse ? Theme.on_primary : Theme.foreground
                                    }
                                    MouseArea {
                                        id: useMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ffRoot.activatePreset(modelData.name)
                                    }
                                }
                            }
                        }
                    }
                }

                // ── TAB 1: IMAGES GALLERY ────────────────────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8
                    visible: ffRoot.leftTab === 1

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 9
                        color: Theme.accent
                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            Image { anchors.verticalCenter: parent.verticalCenter; width: 13; height: 13; source: ffRoot.uploadSvg; sourceSize: Qt.size(26, 26) }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "Import Logo Image..."; color: Theme.on_primary; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: imageFileDialog.open()
                        }
                    }

                    // Drag & Drop Zone + Thumbnail Grid
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        DropArea {
                            id: imgDropArea
                            anchors.fill: parent
                            onDropped: function(drop) {
                                if (drop.hasUrls && drop.urls.length > 0) {
                                    ffRoot.importImageUrl(drop.urls[0].toString())
                                }
                            }
                        }

                        GridView {
                            id: imgGridView
                            anchors.fill: parent
                            clip: true
                            cellWidth: Math.floor(width / 2)
                            cellHeight: 134
                            model: ffRoot.imagesList
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                            delegate: Item {
                                required property var modelData
                                width: imgGridView.cellWidth
                                height: imgGridView.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 3
                                    radius: 10
                                    color: Theme.alpha(Theme.background, 0.55)
                                    border.width: 1
                                    border.color: imgCardMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.12)

                                    MouseArea {
                                        id: imgCardMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.NoButton
                                    }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 6
                                        spacing: 4

                                        Rectangle {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            radius: 7
                                            color: Theme.alpha(Theme.surface, 0.55)
                                            clip: true
                                            Image {
                                                anchors.fill: parent
                                                anchors.margins: 3
                                                source: modelData.url
                                                sourceSize: Qt.size(180, 180)
                                                fillMode: Image.PreserveAspectFit
                                                smooth: true
                                                asynchronous: true
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name
                                            color: Theme.foreground
                                            font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Medium
                                            elide: Text.ElideRight
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            Rectangle {
                                                Layout.fillWidth: true; height: 22; radius: 6
                                                color: useImgM.containsMouse ? Theme.accent : Theme.alpha(Theme.accent, 0.18)
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Use Logo"
                                                    font.family: "Outfit"; font.pixelSize: 9; font.weight: Font.Bold
                                                    color: useImgM.containsMouse ? Theme.on_primary : Theme.accent
                                                }
                                                MouseArea {
                                                    id: useImgM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: ffRoot.applyImageToPreset(modelData.name)
                                                }
                                            }
                                            Rectangle {
                                                width: 22; height: 22; radius: 6
                                                color: delImgM.containsMouse ? Theme.alpha(Theme.error, 0.25) : Theme.alpha(Theme.surface, 0.50)
                                                Image { anchors.centerIn: parent; width: 11; height: 11; source: ffRoot.trashSvg; sourceSize: Qt.size(22, 22) }
                                                MouseArea {
                                                    id: delImgM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        actionProc.actionKind = "delete-image"
                                                        actionProc.command = ["python3", ffRoot.backendScript, "delete-image", modelData.name]
                                                        actionProc.running = true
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

                // ── TAB 2: ASCII ART FILES ───────────────────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8
                    visible: ffRoot.leftTab === 2

                    Rectangle {
                        Layout.fillWidth: true
                        height: 34
                        radius: 9
                        color: Theme.accent
                        Row {
                            anchors.centerIn: parent
                            spacing: 6
                            Image { anchors.verticalCenter: parent.verticalCenter; width: 13; height: 13; source: ffRoot.plusSvg; sourceSize: Qt.size(26, 26) }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "New ASCII Art File"; color: Theme.on_primary; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ffRoot.modalMode = "new_ascii"
                                ffRoot.modalInputText = "custom.txt"
                            }
                        }
                    }

                    ListView {
                        id: asciiListView
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: ffRoot.asciiList
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                        delegate: Rectangle {
                            required property var modelData
                            width: asciiListView.width
                            height: 54
                            radius: 10
                            readonly property bool isSel: ffRoot.selectedAsciiName === modelData.name
                            color: isSel ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                            border.width: 1; border.color: isSel ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ffRoot.loadAsciiFile(modelData.name)
                                    ffRoot.editorTab = 2
                                }
                            }

                            RowLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 6
                                Column {
                                    Layout.fillWidth: true; spacing: 2
                                    Text { width: parent.width; elide: Text.ElideRight; text: modelData.name; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    Text { text: (modelData.lines || 0) + " lines"; color: Theme.alpha(Theme.foreground, 0.55); font.family: "Outfit"; font.pixelSize: 10 }
                                }
                                Rectangle {
                                    Layout.preferredWidth: 38; Layout.preferredHeight: 24; radius: 6
                                    color: useAscM.containsMouse ? Theme.accent : Theme.alpha(Theme.accent, 0.18)
                                    Text { anchors.centerIn: parent; text: "Use"; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold; color: useAscM.containsMouse ? Theme.on_primary : Theme.accent }
                                    MouseArea {
                                        id: useAscM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: ffRoot.applyAsciiToPreset(modelData.name)
                                    }
                                }
                                Rectangle {
                                    Layout.preferredWidth: 24; Layout.preferredHeight: 24; radius: 6
                                    color: Theme.alpha(Theme.surface, 0.65)
                                    Image { anchors.centerIn: parent; width: 11; height: 11; source: ffRoot.trashSvg; sourceSize: Qt.size(22, 22) }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            actionProc.actionKind = "delete-ascii"
                                            actionProc.command = ["python3", ffRoot.backendScript, "delete-ascii", modelData.name]
                                            actionProc.running = true
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // RIGHT COLUMN: STUDIO HEADER + LIVE PREVIEW + VISUAL/RAW/ASCII EDITOR
        // ═════════════════════════════════════════════════════════════════════
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            // Inline Create / Rename / Duplicate Modal Strip
            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: 12
                visible: ffRoot.modalMode.length > 0
                color: Theme.alpha(Theme.accent, 0.14)
                border.width: 1; border.color: Theme.accent

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    spacing: 8

                    Text {
                        text: ffRoot.modalMode === "new_preset" ? "New Preset:" : (ffRoot.modalMode === "dup_preset" ? "Duplicate As:" : (ffRoot.modalMode === "rename_preset" ? "Rename To:" : "New ASCII File:"))
                        color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold
                    }

                    Rectangle {
                        Layout.fillWidth: true; height: 28; radius: 7
                        color: Theme.alpha(Theme.background, 0.70)
                        border.width: 1; border.color: Theme.alpha(Theme.accent, 0.40)
                        TextInput {
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 12
                            text: ffRoot.modalInputText
                            onTextEdited: ffRoot.modalInputText = text
                        }
                    }

                    Rectangle {
                        width: 68; height: 28; radius: 7; color: Theme.accent
                        Text { anchors.centerIn: parent; text: "Confirm"; color: Theme.on_primary; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var nm = ffRoot.modalInputText.trim()
                                if (!nm || actionProc.running) return
                                if (ffRoot.modalMode === "new_preset") {
                                    actionProc.actionKind = "create-preset"
                                    actionProc.command = ["python3", ffRoot.backendScript, "create-preset", nm]
                                    actionProc.running = true
                                } else if (ffRoot.modalMode === "dup_preset") {
                                    actionProc.actionKind = "create-preset"
                                    actionProc.command = ["python3", ffRoot.backendScript, "create-preset", nm, ffRoot.selectedPresetName]
                                    actionProc.running = true
                                } else if (ffRoot.modalMode === "rename_preset") {
                                    actionProc.actionKind = "rename-preset"
                                    actionProc.command = ["python3", ffRoot.backendScript, "rename-preset", ffRoot.selectedPresetName, nm]
                                    actionProc.running = true
                                } else if (ffRoot.modalMode === "new_ascii") {
                                    actionProc.actionKind = "create-ascii"
                                    actionProc.command = ["python3", ffRoot.backendScript, "save-ascii", nm, "--content", "  /\\_/\\\n ( o.o )\n  > ^ <\n"]
                                    actionProc.running = true
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: 60; height: 28; radius: 7
                        color: Theme.alpha(Theme.surface, 0.65)
                        Text { anchors.centerIn: parent; text: "Cancel"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.modalMode = "" }
                    }
                }
            }

            // 1. TOP PRESET ACTION TOOLBAR
            Rectangle {
                Layout.fillWidth: true
                height: 54
                radius: 14
                color: Theme.alpha(Theme.surface, 0.48)
                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.18)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    spacing: 10

                    Column {
                        Layout.fillWidth: true
                        spacing: 2
                        Row {
                            spacing: 8
                            Text {
                                text: ffRoot.selectedPresetName ? (ffRoot.selectedPresetName + ".jsonc") : "No Preset Selected"
                                color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 14; font.weight: Font.Bold
                            }
                            Rectangle {
                                visible: ffRoot.isDirty
                                height: 18; radius: 9; width: unTxt.implicitWidth + 12
                                color: Theme.alpha("#f59e0b", 0.22); border.width: 1; border.color: "#f59e0b"
                                Text { id: unTxt; anchors.centerIn: parent; text: "UNSAVED"; color: "#f59e0b"; font.family: "Outfit"; font.pixelSize: 9; font.weight: Font.Bold }
                            }
                        }
                        Text {
                            text: ffRoot.statusBanner.length > 0
                                ? ffRoot.statusBanner
                                : ("~/.local/share/fastfetch/presets/" + (ffRoot.selectedPresetName || "") + ".jsonc")
                            color: ffRoot.statusBanner.length > 0
                                ? (ffRoot.statusIsError ? Theme.error : "#10b981")
                                : Theme.alpha(Theme.foreground, 0.50)
                            font.family: "Outfit"; font.pixelSize: 10
                        }
                    }

                    // Rename preset
                    Rectangle {
                        Layout.preferredWidth: 30; Layout.preferredHeight: 30; radius: 8
                        color: Theme.alpha(Theme.background, 0.55)
                        border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.12)
                        visible: ffRoot.selectedPresetName.length > 0
                        Image { anchors.centerIn: parent; width: 13; height: 13; source: ffRoot.editSvg; sourceSize: Qt.size(26, 26) }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { ffRoot.modalMode = "rename_preset"; ffRoot.modalInputText = ffRoot.selectedPresetName }
                        }
                    }

                    // Delete preset (2-click safety confirm)
                    Rectangle {
                        Layout.preferredWidth: ffRoot.confirmDeletePreset === ffRoot.selectedPresetName ? 72 : 30
                        Layout.preferredHeight: 30; radius: 8
                        color: ffRoot.confirmDeletePreset === ffRoot.selectedPresetName ? Theme.alpha(Theme.error, 0.28) : Theme.alpha(Theme.background, 0.55)
                        border.width: 1; border.color: ffRoot.confirmDeletePreset === ffRoot.selectedPresetName ? Theme.error : Theme.alpha(Theme.foreground, 0.12)
                        visible: ffRoot.selectedPresetName.length > 0 && ffRoot.presetsList.length > 1

                        Image {
                            visible: ffRoot.confirmDeletePreset !== ffRoot.selectedPresetName
                            anchors.centerIn: parent; width: 13; height: 13; source: ffRoot.trashSvg; sourceSize: Qt.size(26, 26)
                        }
                        Text {
                            visible: ffRoot.confirmDeletePreset === ffRoot.selectedPresetName
                            anchors.centerIn: parent; text: "Confirm?"; color: Theme.error; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (ffRoot.confirmDeletePreset !== ffRoot.selectedPresetName) {
                                    ffRoot.confirmDeletePreset = ffRoot.selectedPresetName
                                } else {
                                    actionProc.actionKind = "delete-preset"
                                    actionProc.command = ["python3", ffRoot.backendScript, "delete-preset", ffRoot.selectedPresetName]
                                    actionProc.running = true
                                }
                            }
                        }
                    }

                    // Wallpaper sync lock toggle
                    Row {
                        spacing: 6
                        visible: ffRoot.selectedPresetName.length > 0
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Protect"
                            color: Theme.alpha(Theme.foreground, 0.78)
                            font.family: "Outfit"; font.pixelSize: 11
                        }
                        CapsuleSwitch {
                            anchors.verticalCenter: parent.verticalCenter
                            checked: ffRoot.presetLocked
                            onToggled: ffRoot.togglePresetLock(checked)
                        }
                    }

                    // Test in Kitty
                    Rectangle {
                        Layout.preferredWidth: kRow.implicitWidth + 18
                        Layout.preferredHeight: 30; radius: 8
                        color: kMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.background, 0.55)
                        border.width: 1; border.color: Theme.alpha(Theme.accent, 0.28)
                        visible: ffRoot.selectedPresetName.length > 0
                        Row {
                            id: kRow; anchors.centerIn: parent; spacing: 5
                            Image { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 12; source: ffRoot.terminalSvg; sourceSize: Qt.size(24, 24) }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "Kitty"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Medium }
                        }
                        MouseArea {
                            id: kMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (ffRoot.isDirty && ffRoot.rawJsoncText) {
                                    var py = "import subprocess, sys; p='/tmp/ff_kitty_preview.jsonc'; open(p,'w',encoding='utf-8').write(sys.argv[1]); subprocess.Popen(['kitty','--hold','fastfetch','--config',p])"
                                    Quickshell.execDetached(["python3", "-c", py, ffRoot.rawJsoncText])
                                } else {
                                    var cfgPath = ffRoot.homeDir + "/.local/share/fastfetch/presets/" + ffRoot.selectedPresetName + ".jsonc"
                                    Quickshell.execDetached(["kitty", "--hold", "fastfetch", "--config", cfgPath])
                                }
                            }
                        }
                    }

                    // Activate Preset
                    Rectangle {
                        Layout.preferredWidth: actRow.implicitWidth + 18
                        Layout.preferredHeight: 30; radius: 8
                        visible: ffRoot.selectedPresetName.length > 0 && ffRoot.selectedPresetName !== ffRoot.activePresetName
                        color: actBtnM.containsMouse ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.background, 0.55)
                        border.width: 1; border.color: Theme.accent
                        Row {
                            id: actRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "Set Active"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        MouseArea {
                            id: actBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: ffRoot.activatePreset(ffRoot.selectedPresetName)
                        }
                    }

                    // Save Preset Button
                    Rectangle {
                        Layout.preferredWidth: 76; Layout.preferredHeight: 30; radius: 8
                        visible: ffRoot.selectedPresetName.length > 0
                        color: ffRoot.isDirty ? Theme.accent : Theme.alpha(Theme.surface, 0.55)
                        border.width: 1; border.color: ffRoot.isDirty ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)
                        Row {
                            anchors.centerIn: parent; spacing: 5
                            Image { visible: ffRoot.isDirty; anchors.verticalCenter: parent.verticalCenter; width: 11; height: 11; source: ffRoot.checkSvg; sourceSize: Qt.size(22, 22) }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "Save"; color: ffRoot.isDirty ? Theme.on_primary : Theme.foreground; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: ffRoot.saveCurrentPreset()
                        }
                    }
                }
            }

            // 2. LIVE FASTFETCH TERMINAL PREVIEW CARD
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: ffRoot.previewCollapsed ? 38 : 228
                radius: 14
                color: "#090a0e"
                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.25)
                clip: true

                Behavior on Layout.preferredHeight { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Image { Layout.preferredWidth: 13; Layout.preferredHeight: 13; source: ffRoot.terminalSvg; sourceSize: Qt.size(26, 26) }
                        Text {
                            text: "LIVE FASTFETCH PREVIEW"
                            color: Theme.accent; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1.0
                        }
                        Rectangle {
                            height: 18; radius: 9; width: plmTxt.implicitWidth + 12
                            color: Theme.alpha(Theme.surface, 0.70)
                            Text { id: plmTxt; anchors.centerIn: parent; text: ffRoot.previewLogoMode.toUpperCase(); color: Theme.alpha(Theme.foreground, 0.75); font.family: "Outfit"; font.pixelSize: 9; font.weight: Font.Bold }
                        }
                        Item { Layout.fillWidth: true }

                        Rectangle {
                            width: 24; height: 22; radius: 6; color: Theme.alpha(Theme.surface, 0.60)
                            Image { anchors.centerIn: parent; width: 11; height: 11; source: ffRoot.refreshSvg; sourceSize: Qt.size(22, 22) }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.refreshPreview() }
                        }

                        Rectangle {
                            width: 56; height: 22; radius: 6; color: Theme.alpha(Theme.surface, 0.60)
                            Text { anchors.centerIn: parent; text: ffRoot.previewCollapsed ? "Show" : "Hide"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 10 }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.previewCollapsed = !ffRoot.previewCollapsed }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10 + (logoPreviewBox.pRight * 6)
                        visible: !ffRoot.previewCollapsed

                        // Logo Preview Container (tracks height & padding in real time)
                        Rectangle {
                            id: logoPreviewBox
                            readonly property var logoCfg: (ffRoot.parsedObj && ffRoot.parsedObj.logo && typeof ffRoot.parsedObj.logo === "object") ? ffRoot.parsedObj.logo : ({})
                            readonly property var logoPad: (logoCfg.padding && typeof logoCfg.padding === "object") ? logoCfg.padding : ({})
                            readonly property int pTop: logoPad.top !== undefined ? Math.max(0, logoPad.top) : 0
                            readonly property int pLeft: logoPad.left !== undefined ? Math.max(0, logoPad.left) : 0
                            readonly property int pRight: logoPad.right !== undefined ? Math.max(0, logoPad.right) : 0
                            readonly property int lHeightRows: logoCfg.height !== undefined ? Math.max(4, logoCfg.height) : 12

                            Layout.preferredWidth: 184 + (pLeft + pRight) * 5
                            Layout.fillHeight: true
                            radius: 10
                            visible: ffRoot.previewLogoMode !== "none"
                            color: Theme.alpha(Theme.surface, 0.25)
                            border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.06)
                            clip: true

                            Image {
                                visible: ffRoot.previewLogoMode === "image" && ffRoot.previewImageUrl.length > 0
                                source: ffRoot.previewImageUrl
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                x: 8 + logoPreviewBox.pLeft * 6
                                y: 6 + logoPreviewBox.pTop * 8
                                width: Math.max(36, logoPreviewBox.width - x - 8 - logoPreviewBox.pRight * 6)
                                height: Math.max(32, Math.min(logoPreviewBox.height - y - 6, logoPreviewBox.lHeightRows * 10))
                            }

                            Flickable {
                                anchors.fill: parent
                                anchors.topMargin: 6 + logoPreviewBox.pTop * 8
                                anchors.leftMargin: 8 + logoPreviewBox.pLeft * 6
                                anchors.rightMargin: 8 + logoPreviewBox.pRight * 6
                                anchors.bottomMargin: 6
                                visible: ffRoot.previewLogoMode === "ascii"
                                contentWidth: ascPrevTxt.implicitWidth
                                contentHeight: ascPrevTxt.implicitHeight
                                clip: true
                                Text {
                                    id: ascPrevTxt
                                    textFormat: Text.RichText
                                    text: ffRoot.previewAsciiHtml
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 8
                                }
                            }

                            Column {
                                anchors.top: parent.top
                                anchors.topMargin: Math.max(12, 8 + logoPreviewBox.pTop * 10)
                                anchors.left: parent.left
                                anchors.leftMargin: Math.max(8, 8 + logoPreviewBox.pLeft * 8)
                                anchors.right: parent.right
                                anchors.rightMargin: Math.max(8, 8 + logoPreviewBox.pRight * 8)
                                spacing: 4
                                visible: ffRoot.previewLogoMode === "distro"
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "DISTRO LOGO"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.source) ? String(ffRoot.parsedObj.logo.source) : "auto"
                                    color: Theme.alpha(Theme.foreground, 0.70); font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                                }
                            }

                            // Compact live geometry telemetry pill
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.right: parent.right
                                anchors.margins: 5
                                height: 15; radius: 5
                                width: geoTxt.implicitWidth + 8
                                color: Theme.alpha("#090a0e", 0.78)
                                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.22)
                                Text {
                                    id: geoTxt
                                    anchors.centerIn: parent
                                    text: (ffRoot.previewLogoMode === "image" ? ("H:" + logoPreviewBox.lHeightRows + "  ") : "") + "P:" + logoPreviewBox.pTop + "/" + logoPreviewBox.pLeft + "/" + logoPreviewBox.pRight
                                    color: Theme.alpha(Theme.foreground, 0.70)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 8
                                }
                            }
                        }

                        // Rendered Modules Readout
                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentWidth: Math.max(width, modPrevText.implicitWidth + 12)
                            contentHeight: modPrevText.implicitHeight + 8
                            clip: true
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                            Text {
                                id: modPrevText
                                textFormat: Text.RichText
                                text: ffRoot.previewModulesHtml
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }

            // 3. TABBED CONFIG EDITOR (Visual Builder | Raw JSONC | ASCII Editor)
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 16
                color: Theme.alpha(Theme.surface, 0.42)
                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.18)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    // Editor Tabs Header
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { idx: 0, label: "Visual Builder" },
                                { idx: 1, label: "Raw JSONC" },
                                { idx: 2, label: "ASCII Art Editor" }
                            ]
                            Rectangle {
                                height: 30; radius: 8
                                width: edTabTxt.implicitWidth + 24
                                readonly property bool sel: ffRoot.editorTab === modelData.idx
                                color: sel ? Theme.accent : (edMouse.containsMouse ? Theme.alpha(Theme.surface, 0.85) : Theme.alpha(Theme.background, 0.50))
                                border.width: 1; border.color: sel ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                                Text { id: edTabTxt; anchors.centerIn: parent; text: modelData.label; color: sel ? Theme.on_primary : Theme.foreground; font.family: "Outfit"; font.pixelSize: 11; font.weight: sel ? Font.Bold : Font.Medium }
                                MouseArea { id: edMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.editorTab = modelData.idx }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            visible: ffRoot.editorTab === 1
                            text: ffRoot.presetValid ? "Valid JSONC" : ffRoot.jsonError
                            color: ffRoot.presetValid ? "#10b981" : Theme.error
                            font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Medium
                            elide: Text.ElideRight
                            Layout.maximumWidth: 320
                        }
                    }

                    // ── EDITOR TAB 0: VISUAL BUILDER ─────────────────────────
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        visible: ffRoot.editorTab === 0
                        contentWidth: availableWidth

                        ColumnLayout {
                            width: parent.width
                            spacing: 12

                            // A. Logo & Media Card
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: logoCardCol.implicitHeight + 24
                                radius: 12
                                color: Theme.alpha(Theme.background, 0.45)
                                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.16)

                                ColumnLayout {
                                    id: logoCardCol
                                    anchors.fill: parent; anchors.margins: 12
                                    spacing: 10

                                    Text { text: "LOGO & ARTWORK"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 0.8 }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        Text { Layout.preferredWidth: 110; text: "Logo Source Type"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                        ModernDropdown {
                                            Layout.fillWidth: true; implicitHeight: 30
                                            model: ["Image File", "ASCII Art File", "Distro / Auto", "Disabled (None)"]
                                            currentValue: {
                                                var m = ffRoot.getLogoMode()
                                                if (m === "image") return "Image File"
                                                if (m === "ascii") return "ASCII Art File"
                                                if (m === "none") return "Disabled (None)"
                                                return "Distro / Auto"
                                            }
                                            onSelected: function(v) {
                                                if (v === "Image File") {
                                                    var firstImg = ffRoot.imagesList.length > 0 ? ffRoot.imagesList[0].name : "shell-ninja.png"
                                                    ffRoot.applyImageToPreset(firstImg)
                                                } else if (v === "ASCII Art File") {
                                                    var firstAsc = ffRoot.asciiList.length > 0 ? ffRoot.asciiList[0].name : "cat.txt"
                                                    ffRoot.applyAsciiToPreset(firstAsc)
                                                } else if (v === "Disabled (None)") {
                                                    ffRoot.setLogoField("type", "none")
                                                } else {
                                                    var pair = ffRoot.getLogoObj()
                                                    pair.logo.source = "arch"
                                                    if (pair.logo.type === "none" || pair.logo.type === "kitty") pair.logo.type = "auto"
                                                    pair.base.logo = pair.logo
                                                    ffRoot.commitParsedUpdate(pair.base)
                                                }
                                            }
                                        }
                                    }

                                    // Contextual Source Picker
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        visible: ffRoot.getLogoMode() === "image"
                                        Text { Layout.preferredWidth: 110; text: "Image File"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                        ModernDropdown {
                                            Layout.fillWidth: true; implicitHeight: 30
                                            model: ffRoot.imagesList.map(function(i) { return i.name })
                                            currentValue: {
                                                var s = (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.source) ? String(ffRoot.parsedObj.logo.source) : ""
                                                var parts = s.split("/")
                                                return parts[parts.length - 1]
                                            }
                                            onSelected: function(v) { ffRoot.setLogoField("source", "~/.local/share/fastfetch/images/" + v) }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        visible: ffRoot.getLogoMode() === "ascii"
                                        Text { Layout.preferredWidth: 110; text: "ASCII Art File"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                        ModernDropdown {
                                            Layout.fillWidth: true; implicitHeight: 30
                                            model: ffRoot.asciiList.map(function(a) { return a.name })
                                            currentValue: {
                                                var s = (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.source) ? String(ffRoot.parsedObj.logo.source) : ""
                                                var parts = s.split("/")
                                                return parts[parts.length - 1]
                                            }
                                            onSelected: function(v) { ffRoot.setLogoField("source", "~/.local/share/fastfetch/ascii/" + v) }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        visible: ffRoot.getLogoMode() === "distro"
                                        Text { Layout.preferredWidth: 110; text: "Distro / Preset"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                        Rectangle {
                                            Layout.fillWidth: true; height: 30; radius: 7
                                            color: Theme.alpha(Theme.surface, 0.65); border.width: 1; border.color: Theme.alpha(Theme.accent, 0.25)
                                            TextInput {
                                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                                verticalAlignment: TextInput.AlignVCenter
                                                color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11
                                                text: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.source) ? String(ffRoot.parsedObj.logo.source) : "arch"
                                                onEditingFinished: ffRoot.setLogoField("source", text)
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        visible: ffRoot.getLogoMode() !== "none"
                                        Text { Layout.preferredWidth: 110; text: "Renderer Type"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                        ModernDropdown {
                                            Layout.fillWidth: true; implicitHeight: 30
                                            model: ["auto", "kitty", "kitty-direct", "chafa", "sixel", "iterm", "raw"]
                                            currentValue: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.type) ? String(ffRoot.parsedObj.logo.type) : "auto"
                                            onSelected: function(v) { ffRoot.setLogoField("type", v) }
                                        }
                                    }

                                    // Height + Padding Sliders (instant real-time preview)
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12
                                        visible: ffRoot.getLogoMode() !== "none"

                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 2
                                            visible: ffRoot.getLogoMode() === "image"
                                            RowLayout {
                                                Text { text: "Logo Height"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: Math.round(logoHeightSlider.value) + " rows"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                                            }
                                            ModernSlider {
                                                id: logoHeightSlider; Layout.fillWidth: true
                                                from: 4; to: 30; stepSize: 1
                                                onMoved: ffRoot.setLogoField("height", Math.round(value))
                                                Binding {
                                                    target: logoHeightSlider; property: "value"; when: !logoHeightSlider.pressed
                                                    value: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.height !== undefined) ? ffRoot.parsedObj.logo.height : 12
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 2
                                            RowLayout {
                                                Text { text: "Top Pad"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: Math.round(logoTopSlider.value); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                                            }
                                            ModernSlider {
                                                id: logoTopSlider; Layout.fillWidth: true
                                                from: 0; to: 10; stepSize: 1
                                                onMoved: ffRoot.setLogoPadding("top", Math.round(value))
                                                Binding {
                                                    target: logoTopSlider; property: "value"; when: !logoTopSlider.pressed
                                                    value: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.padding && ffRoot.parsedObj.logo.padding.top !== undefined) ? ffRoot.parsedObj.logo.padding.top : 0
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 2
                                            RowLayout {
                                                Text { text: "Left Pad"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: Math.round(logoLeftSlider.value); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                                            }
                                            ModernSlider {
                                                id: logoLeftSlider; Layout.fillWidth: true
                                                from: 0; to: 10; stepSize: 1
                                                onMoved: ffRoot.setLogoPadding("left", Math.round(value))
                                                Binding {
                                                    target: logoLeftSlider; property: "value"; when: !logoLeftSlider.pressed
                                                    value: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.padding && ffRoot.parsedObj.logo.padding.left !== undefined) ? ffRoot.parsedObj.logo.padding.left : 0
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 2
                                            RowLayout {
                                                Text { text: "Right Pad"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                                Item { Layout.fillWidth: true }
                                                Text { text: Math.round(logoRightSlider.value); color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold }
                                            }
                                            ModernSlider {
                                                id: logoRightSlider; Layout.fillWidth: true
                                                from: 0; to: 10; stepSize: 1
                                                onMoved: ffRoot.setLogoPadding("right", Math.round(value))
                                                Binding {
                                                    target: logoRightSlider; property: "value"; when: !logoRightSlider.pressed
                                                    value: (ffRoot.parsedObj && ffRoot.parsedObj.logo && ffRoot.parsedObj.logo.padding && ffRoot.parsedObj.logo.padding.right !== undefined) ? ffRoot.parsedObj.logo.padding.right : 0
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // B. Display & Formatting Card
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: dispCardCol.implicitHeight + 24
                                radius: 12
                                color: Theme.alpha(Theme.background, 0.45)
                                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.16)

                                ColumnLayout {
                                    id: dispCardCol
                                    anchors.fill: parent; anchors.margins: 12
                                    spacing: 8

                                    Text { text: "DISPLAY & SEPARATOR"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 0.8 }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 10
                                        Text { Layout.preferredWidth: 110; text: "Key Separator"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                        Rectangle {
                                            Layout.fillWidth: true; height: 30; radius: 7
                                            color: Theme.alpha(Theme.surface, 0.65); border.width: 1; border.color: Theme.alpha(Theme.accent, 0.25)
                                            TextInput {
                                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                                verticalAlignment: TextInput.AlignVCenter
                                                color: Theme.foreground; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11
                                                text: (ffRoot.parsedObj && ffRoot.parsedObj.display && ffRoot.parsedObj.display.separator !== undefined) ? String(ffRoot.parsedObj.display.separator) : "  "
                                                onEditingFinished: ffRoot.setDisplayField("separator", text)
                                            }
                                        }
                                    }
                                }
                            }

                            // C. Modules Pipeline Card
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: modsCardCol.implicitHeight + 24
                                radius: 12
                                color: Theme.alpha(Theme.background, 0.45)
                                border.width: 1; border.color: Theme.alpha(Theme.accent, 0.16)

                                ColumnLayout {
                                    id: modsCardCol
                                    anchors.fill: parent; anchors.margins: 12
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "MODULES PIPELINE (" + ffRoot.getModulesArray().length + ")"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 0.8 }
                                        Item { Layout.fillWidth: true }
                                        ModernDropdown {
                                            Layout.preferredWidth: 150; implicitHeight: 26
                                            model: ["+ Add Module..."].concat(ffRoot.availableModuleTypes)
                                            currentValue: "+ Add Module..."
                                            onSelected: function(v) {
                                                if (v !== "+ Add Module...") ffRoot.addModule(v)
                                            }
                                        }
                                    }

                                    Repeater {
                                        model: ffRoot.getModulesArray()
                                        Rectangle {
                                            required property var modelData
                                            required property int index
                                            Layout.fillWidth: true
                                            height: 40
                                            radius: 8
                                            color: Theme.alpha(Theme.surface, 0.52)
                                            border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.08)

                                            readonly property string modType: (typeof modelData === "string") ? modelData : (modelData.type || "custom")
                                            readonly property bool isObj: (typeof modelData === "object" && modelData !== null)

                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 8

                                                Rectangle {
                                                    Layout.preferredWidth: 88; Layout.preferredHeight: 22; radius: 6
                                                    color: Theme.alpha(Theme.accent, 0.16)
                                                    Text { anchors.centerIn: parent; text: modType; color: Theme.accent; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10; font.weight: Font.Bold; elide: Text.ElideRight; width: parent.width - 8; horizontalAlignment: Text.AlignHCenter }
                                                }

                                                Rectangle {
                                                    Layout.fillWidth: true; Layout.preferredHeight: 26; radius: 6
                                                    visible: isObj && modType !== "custom"
                                                    color: Theme.alpha(Theme.background, 0.55)
                                                    TextInput {
                                                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                                        verticalAlignment: TextInput.AlignVCenter
                                                        color: Theme.foreground; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                                                        text: (isObj && modelData.key !== undefined) ? String(modelData.key) : ""
                                                        onEditingFinished: ffRoot.updateModuleAt(index, function(o) { o.key = text; return o })
                                                    }
                                                }

                                                Rectangle {
                                                    Layout.fillWidth: true; Layout.preferredHeight: 26; radius: 6
                                                    visible: isObj && modType === "custom"
                                                    color: Theme.alpha(Theme.background, 0.55)
                                                    TextInput {
                                                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                                                        verticalAlignment: TextInput.AlignVCenter
                                                        color: Theme.foreground; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 10
                                                        text: (isObj && modelData.format !== undefined) ? String(modelData.format) : ""
                                                        onEditingFinished: ffRoot.updateModuleAt(index, function(o) { o.format = text; return o })
                                                    }
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    visible: !isObj
                                                    text: "(preset item)"
                                                    color: Theme.alpha(Theme.foreground, 0.45); font.family: "Outfit"; font.pixelSize: 10
                                                }

                                                Rectangle {
                                                    Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 5
                                                    color: Theme.alpha(Theme.background, 0.60)
                                                    Text { anchors.centerIn: parent; text: "↑"; color: Theme.foreground; font.pixelSize: 11 }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.moveModule(index, -1) }
                                                }
                                                Rectangle {
                                                    Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 5
                                                    color: Theme.alpha(Theme.background, 0.60)
                                                    Text { anchors.centerIn: parent; text: "↓"; color: Theme.foreground; font.pixelSize: 11 }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.moveModule(index, 1) }
                                                }
                                                Rectangle {
                                                    Layout.preferredWidth: 22; Layout.preferredHeight: 22; radius: 5
                                                    color: Theme.alpha(Theme.error, 0.16)
                                                    Text { anchors.centerIn: parent; text: "✕"; color: Theme.error; font.pixelSize: 10; font.weight: Font.Bold }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.removeModule(index) }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── EDITOR TAB 1: RAW JSONC CODE EDITOR ──────────────────
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        visible: ffRoot.editorTab === 1

                        TextArea {
                            id: rawJsonEditor
                            width: parent.width
                            text: ffRoot.rawJsoncText
                            color: Theme.foreground
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            wrapMode: TextEdit.NoWrap
                            background: Rectangle { color: "#090a0e"; radius: 10; border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.10) }
                            padding: 12
                            onTextChanged: {
                                if (!ffRoot._syncingText) {
                                    ffRoot.rawJsoncText = text
                                    ffRoot.isDirty = true
                                    ffRoot.scheduleDraftPreview()
                                }
                            }
                        }
                    }

                    // ── EDITOR TAB 2: ASCII ART EDITOR ───────────────────────
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8
                        visible: ffRoot.editorTab === 2

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text {
                                text: ffRoot.selectedAsciiName ? ("Editing ~/.local/share/fastfetch/ascii/" + ffRoot.selectedAsciiName) : "Select or create an ASCII file from the left panel"
                                color: Theme.alpha(Theme.foreground, 0.72); font.family: "Outfit"; font.pixelSize: 11
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                width: 110; height: 28; radius: 7
                                visible: ffRoot.selectedAsciiName.length > 0
                                color: Theme.alpha(Theme.accent, 0.18); border.width: 1; border.color: Theme.accent
                                Text { anchors.centerIn: parent; text: "Use in Preset"; color: Theme.accent; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.applyAsciiToPreset(ffRoot.selectedAsciiName) }
                            }
                            Rectangle {
                                width: 92; height: 28; radius: 7
                                visible: ffRoot.selectedAsciiName.length > 0
                                color: ffRoot.asciiDirty ? Theme.accent : Theme.alpha(Theme.surface, 0.65)
                                Text { anchors.centerIn: parent; text: "Save ASCII"; color: ffRoot.asciiDirty ? Theme.on_primary : Theme.foreground; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ffRoot.saveCurrentAscii() }
                            }
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            TextArea {
                                width: parent.width
                                text: ffRoot.asciiEditorText
                                color: Theme.foreground
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                wrapMode: TextEdit.NoWrap
                                background: Rectangle { color: "#090a0e"; radius: 10; border.width: 1; border.color: Theme.alpha(Theme.foreground, 0.10) }
                                padding: 12
                                onTextChanged: {
                                    if (!ffRoot._syncingAscii) {
                                        ffRoot.asciiEditorText = text
                                        ffRoot.asciiDirty = true
                                        ffRoot.scheduleDraftPreview()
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
