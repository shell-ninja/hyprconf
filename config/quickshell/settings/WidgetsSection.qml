import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root
    anchors.fill: parent

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    readonly property string configPath: homeDir + "/.local/share/hyprconf/widgets.json"

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string clockSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>')
    readonly property string waveSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 10v3"/><path d="M6 6v11"/><path d="M10 3v18"/><path d="M14 8v7"/><path d="M18 5v13"/><path d="M22 10v3"/></svg>')
    readonly property string cpuSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="4" width="16" height="16" rx="2"/><rect x="9" y="9" width="6" height="6"/><path d="M9 1v3"/><path d="M15 1v3"/><path d="M9 20v3"/><path d="M15 20v3"/><path d="M20 9h3"/><path d="M20 14h3"/><path d="M1 9h3"/><path d="M1 14h3"/></svg>')
    readonly property string musicSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/></svg>')
    readonly property string weatherSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/></svg>')
    readonly property string moveSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="5 9 2 12 5 15"/><polyline points="9 5 12 2 15 5"/><polyline points="15 19 12 22 9 19"/><polyline points="19 9 22 12 19 15"/><line x1="2" y1="12" x2="22" y2="12"/><line x1="12" y1="2" x2="12" y2="22"/></svg>')
    readonly property string checkSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"/></svg>')

    function tabLibrarySvg(isSelected) {
        var c = isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
        return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/></svg>')
    }

    function tabCustomizerSvg(isSelected) {
        var c = isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
        return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="1" y1="14" x2="7" y2="14"/><line x1="9" y1="8" x2="15" y2="8"/><line x1="17" y1="16" x2="23" y2="16"/></svg>')
    }

    function tabGlobalSvg(isSelected) {
        var c = isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
        return svgUrl('<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="' + c + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>')
    }

    property var widgetsConfig: ({
        enabled: true,
        global_glass_opacity: 0.65,
        widgets: {
            clock: { id: "clock", type: "clock", title: "Desktop Clock", enabled: true, x: 0.50, y: 0.28, width: 360, height: 130, scale: 1.0, format_24h: false, show_seconds: false, show_date: true, show_greeting: true, preset: "editorial_split", font_size: 44, font_family: "Outfit", show_background: true, glass_opacity: 0.65 },
            visualizer: { id: "visualizer", type: "visualizer", title: "Audio Visualizer", enabled: true, x: 0.50, y: 0.74, width: 520, height: 90, scale: 1.0, bar_count: 12, style: "bars", show_background: true, glass_opacity: 0.55 },
            system_monitor: { id: "system_monitor", type: "system_monitor", title: "System Monitor", enabled: true, x: 0.84, y: 0.34, width: 280, height: 230, scale: 1.0, show_cpu: true, show_ram: true, show_disk: true, show_temp: true, show_background: true, glass_opacity: 0.65 },
            audio_player: { id: "audio_player", type: "audio_player", title: "Audio Player", enabled: true, x: 0.16, y: 0.34, width: 380, height: 148, scale: 1.0, compact: false, show_vinyl: true, show_visualizer: true, hide_when_idle: false, show_background: true, glass_opacity: 0.65 },
            weather: { id: "weather", type: "weather", title: "Weather Forecast", enabled: true, x: 0.16, y: 0.65, width: 320, height: 125, scale: 1.0, show_background: true, use_fahrenheit: false, show_details: true, show_location: true, glass_opacity: 0.65 }
        }
    })

    property string selectedWidgetId: "clock"
    property int activeTab: 0 // 0: Library, 1: Properties, 2: Global
    property bool isDirty: false
    property bool showGrid: true
    property bool previewDim: false

    // Load widgets.json
    Process {
        id: jsonReader
        command: ["python3", "-c", "import json, os; p1=os.path.expanduser('~/.local/share/hyprconf/widgets.json'); p2=os.path.expanduser('~/.hyprconf/quickshell/widgets/widgets.json'); p=p1 if os.path.exists(p1) else p2; print(open(p, encoding='utf-8').read() if os.path.exists(p) else '{}')"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0) return
                try {
                    var parsed = JSON.parse(text.trim())
                    if (parsed && parsed.widgets) {
                        root.widgetsConfig = parsed
                        root.isDirty = false
                    }
                } catch(e) {}
            }
        }
    }

    // Save Process
    Process {
        id: jsonWriter
    }

    Timer {
        id: autoSaveTimer
        interval: 250
        repeat: false
        onTriggered: {
            root.saveWidgetsConfig()
        }
    }

    function saveWidgetsConfig() {
        var jsonStr = JSON.stringify(root.widgetsConfig, null, 2)
        jsonWriter.running = false
        jsonWriter.command = [
            "python3", "-c",
            "import sys, os, subprocess, json\n" +
            "data_str = sys.argv[1]\n" +
            "try:\n" +
            "    data = json.loads(data_str)\n" +
            "except Exception:\n" +
            "    data = {}\n" +
            "for p in [os.path.expanduser('~/.local/share/hyprconf/widgets.json'), os.path.expanduser('~/.hyprconf/quickshell/widgets/widgets.json')]:\n" +
            "    os.makedirs(os.path.dirname(p), exist_ok=True)\n" +
            "    with open(p, 'w', encoding='utf-8') as f:\n" +
            "        f.write(data_str)\n" +
            "is_enabled = data.get('enabled', True)\n" +
            "widgets = data.get('widgets', {})\n" +
            "any_widget_enabled = any(w.get('enabled', False) for w in widgets.values() if isinstance(w, dict))\n" +
            "res = subprocess.run(['pgrep', '-x', 'qs'], stdout=subprocess.PIPE, text=True)\n" +
            "pids = res.stdout.strip().split()\n" +
            "is_running = False\n" +
            "for pid in pids:\n" +
            "    try:\n" +
            "        cmd = open(f'/proc/{pid}/cmdline').read().replace('\\x00', ' ')\n" +
            "        if '-c widgets' in cmd:\n" +
            "            is_running = True\n" +
            "            break\n" +
            "    except Exception:\n" +
            "        pass\n" +
            "if is_enabled and any_widget_enabled:\n" +
            "    if is_running:\n" +
            "        subprocess.run(['qs', 'ipc', '-c', 'widgets', 'call', 'widgets', 'setConfig', data_str], stderr=subprocess.DEVNULL)\n" +
            "    else:\n" +
            "        subprocess.run(['bash', os.path.expanduser('~/.hyprconf/hypr/scripts/sh/qs-widgets.sh'), '--reload'], stderr=subprocess.DEVNULL)\n" +
            "else:\n" +
            "    if is_running:\n" +
            "        subprocess.run(['qs', 'ipc', '-c', 'widgets', 'call', 'widgets', 'setConfig', data_str], stderr=subprocess.DEVNULL)\n",
            jsonStr
        ]
        jsonWriter.running = true
        root.isDirty = false
        if (typeof window !== "undefined" && window) {
            window.isDirty = false
            window.toastMessage = "Desktop Widgets Saved & Applied"
            window.showSaveToast = true
            toastHideTimer.restart()
        }
    }

    function reloadConfig() {
        jsonReader.running = false
        jsonReader.running = true
        root.isDirty = false
        if (typeof window !== "undefined" && window && window.activeRootNav === 2) {
            window.isDirty = false
        }
    }

    onIsDirtyChanged: {
        if (typeof window !== "undefined" && window && window.activeRootNav === 2) {
            window.isDirty = root.isDirty
        }
    }

    Timer {
        id: toastHideTimer
        interval: 2200
        repeat: false
        onTriggered: if (typeof window !== "undefined" && window) window.showSaveToast = false
    }

    function updateWidgetPosition(key, newX, newY) {
        if (!root.widgetsConfig || !root.widgetsConfig.widgets || !root.widgetsConfig.widgets[key]) return
        var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
        copy.widgets[key].x = Math.round(newX * 1000) / 1000
        copy.widgets[key].y = Math.round(newY * 1000) / 1000
        root.widgetsConfig = copy
        root.isDirty = true
        autoSaveTimer.restart()
    }

    function updateWidgetScale(key, newScale) {
        if (!root.widgetsConfig || !root.widgetsConfig.widgets || !root.widgetsConfig.widgets[key]) return
        var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
        copy.widgets[key].scale = Math.round(newScale * 100) / 100
        root.widgetsConfig = copy
        root.isDirty = true
        autoSaveTimer.restart()
    }

    function setWidgetEnabled(key, val) {
        if (!root.widgetsConfig || !root.widgetsConfig.widgets || !root.widgetsConfig.widgets[key]) return
        var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
        copy.widgets[key].enabled = val
        if (val) {
            copy.enabled = true
        }
        root.widgetsConfig = copy
        root.isDirty = false
        root.saveWidgetsConfig()
    }

    function updateWidgetOption(key, prop, val) {
        if (!root.widgetsConfig || !root.widgetsConfig.widgets || !root.widgetsConfig.widgets[key]) return
        var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
        copy.widgets[key][prop] = val
        root.widgetsConfig = copy
        root.isDirty = true
        autoSaveTimer.restart()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // ═════════════════════════════════════════════════════════════════════
        // TOP STUDIO COMMAND BAR (Unified Futuristic Header)
        // ═════════════════════════════════════════════════════════════════════
        Rectangle {
            Layout.fillWidth: true
            height: 44
            radius: 14
            color: Theme.alpha(Theme.surface, 0.65)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.22)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 10

                // Layer Status & Title
                Row {
                    spacing: 8
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        width: 8; height: 8; radius: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: (root.widgetsConfig && root.widgetsConfig.enabled !== false) ? Theme.accent : Theme.alpha(Theme.foreground, 0.30)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Desktop Widgets Studio"
                        color: Theme.foreground
                        font.family: "Outfit"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                // Inline Master Enable Capsule
                Rectangle {
                    height: 28
                    radius: 14
                    implicitWidth: masterInlineRow.implicitWidth + 16
                    color: Theme.alpha(Theme.background, 0.55)
                    border.width: 1
                    border.color: (root.widgetsConfig && root.widgetsConfig.enabled !== false) ? Theme.alpha(Theme.accent, 0.40) : Theme.alpha(Theme.foreground, 0.14)

                    Row {
                        id: masterInlineRow
                        anchors.centerIn: parent
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: (root.widgetsConfig && root.widgetsConfig.enabled !== false) ? "Layer Active" : "Layer Paused"
                            color: (root.widgetsConfig && root.widgetsConfig.enabled !== false) ? Theme.accent : Theme.alpha(Theme.foreground, 0.60)
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        CapsuleSwitch {
                            id: swHeaderWidgets
                            anchors.verticalCenter: parent.verticalCenter
                            checked: Boolean(root.widgetsConfig && root.widgetsConfig.enabled !== false)
                            onToggled: {
                                var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                                copy.enabled = swHeaderWidgets.checked
                                root.widgetsConfig = copy
                                root.isDirty = false
                                root.saveWidgetsConfig()
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Quick Stage Actions Cluster
                Row {
                    spacing: 6
                    Layout.alignment: Qt.AlignVCenter

                    // Center X Selected Widget
                    Rectangle {
                        height: 30
                        radius: 15
                        implicitWidth: wCenterTxt.implicitWidth + 18
                        color: wCenterMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.surface, 0.48)
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.24)

                        Text {
                            id: wCenterTxt
                            anchors.centerIn: parent
                            text: "Center X"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: wCenterMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var w = (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets[root.selectedWidgetId])
                                    ? root.widgetsConfig.widgets[root.selectedWidgetId] : null
                                if (w) root.updateWidgetPosition(root.selectedWidgetId, 0.50, w.y)
                            }
                        }
                    }

                    // Presets Button
                    Rectangle {
                        height: 30
                        radius: 15
                        implicitWidth: widgetsPresetTxt.implicitWidth + 18
                        color: widgetsPresetMouse.containsMouse ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.background, 0.50)
                        border.width: 1
                        border.color: widgetsPresetMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)

                        Text {
                            id: widgetsPresetTxt
                            anchors.centerIn: parent
                            text: "Presets"
                            color: widgetsPresetMouse.containsMouse ? Theme.accent : Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: widgetsPresetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: widgetsPresetsModal.open()
                        }
                    }

                    // Reset Layout Button
                    Rectangle {
                        height: 30
                        radius: 15
                        implicitWidth: resetBtnText.implicitWidth + 18
                        color: resetMouse.containsMouse ? Theme.alpha(Theme.surface, 0.90) : Theme.alpha(Theme.surface, 0.48)
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.24)

                        Text {
                            id: resetBtnText
                            anchors.centerIn: parent
                            text: "Reset"
                            color: Theme.foreground
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: resetMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                                if (copy.widgets.clock) { copy.widgets.clock.x = 0.50; copy.widgets.clock.y = 0.28; copy.widgets.clock.scale = 1.0; }
                                if (copy.widgets.visualizer) { copy.widgets.visualizer.x = 0.50; copy.widgets.visualizer.y = 0.74; copy.widgets.visualizer.scale = 1.0; }
                                if (copy.widgets.system_monitor) { copy.widgets.system_monitor.x = 0.84; copy.widgets.system_monitor.y = 0.34; copy.widgets.system_monitor.scale = 1.0; }
                                if (copy.widgets.audio_player) { copy.widgets.audio_player.x = 0.16; copy.widgets.audio_player.y = 0.34; copy.widgets.audio_player.scale = 1.0; }
                                if (copy.widgets.weather) { copy.widgets.weather.x = 0.16; copy.widgets.weather.y = 0.65; copy.widgets.weather.scale = 1.0; }
                                root.widgetsConfig = copy
                                root.isDirty = true
                                autoSaveTimer.restart()
                            }
                        }
                    }

                    Rectangle {
                        width: 1; height: 18
                        color: Theme.alpha(Theme.foreground, 0.15)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Sync / Apply Pill in Header
                    Rectangle {
                        height: 30
                        radius: 15
                        implicitWidth: saveWidgetsHeaderRow.implicitWidth + 18
                        color: root.isDirty ? Theme.accent : Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: root.isDirty ? Theme.accent : Theme.alpha(Theme.accent, 0.26)
                        Behavior on color { ColorAnimation { duration: 140 } }

                        Row {
                            id: saveWidgetsHeaderRow
                            anchors.centerIn: parent
                            spacing: 6

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 12; height: 12
                                source: root.checkSvg
                                visible: !root.isDirty
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.isDirty ? "Apply & Save" : "Synced"
                                color: root.isDirty ? Theme.on_primary : Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: root.isDirty ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (root.isDirty) root.saveWidgetsConfig()
                            }
                        }
                    }
                }
            }
        }

        // ═════════════════════════════════════════════════════════════════════
        // MAIN STUDIO BODY: Framed Canvas Stage (Left) + Inspector (Right)
        // ═════════════════════════════════════════════════════════════════════
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14

            // LEFT: Obsidian Framed 16:9 Stage + Quick Dock Bar
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 16
                color: Theme.alpha(Theme.surface, 0.28)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.18)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 10

                    // Stage Micro-HUD (Aspect Label, Telemetry, Preview Aids)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            height: 24
                            radius: 12
                            implicitWidth: stageMetaRow.implicitWidth + 16
                            color: Theme.alpha(Theme.background, 0.60)
                            border.width: 1
                            border.color: Theme.alpha(Theme.accent, 0.20)

                            Row {
                                id: stageMetaRow
                                anchors.centerIn: parent
                                spacing: 6
                                Image {
                                    width: 12; height: 12
                                    source: root.moveSvg
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    readonly property var selCfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets[root.selectedWidgetId])
                                        ? root.widgetsConfig.widgets[root.selectedWidgetId] : null
                                    text: selCfg
                                        ? (selCfg.title + "   •   X " + Math.round(selCfg.x * 100) + "%   Y " + Math.round(selCfg.y * 100) + "%   •   " + Number(selCfg.scale || 1.0).toFixed(2) + "×")
                                        : "Drag to reposition  •  Corner handle to scale"
                                    color: Theme.alpha(Theme.foreground, 0.85)
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Grid Guide Aid Chip
                        Rectangle {
                            height: 24
                            radius: 12
                            implicitWidth: gridChipTxt.implicitWidth + 16
                            color: root.showGrid ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.background, 0.50)
                            border.width: 1
                            border.color: root.showGrid ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)

                            Text {
                                id: gridChipTxt
                                anchors.centerIn: parent
                                text: "Grid"
                                color: root.showGrid ? Theme.accent : Theme.alpha(Theme.foreground, 0.70)
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.showGrid = !root.showGrid
                            }
                        }

                        // Preview Dimmer Aid Chip (for bright wallpapers)
                        Rectangle {
                            height: 24
                            radius: 12
                            implicitWidth: dimChipTxt.implicitWidth + 16
                            color: root.previewDim ? Theme.alpha(Theme.accent, 0.20) : Theme.alpha(Theme.background, 0.50)
                            border.width: 1
                            border.color: root.previewDim ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)

                            Text {
                                id: dimChipTxt
                                anchors.centerIn: parent
                                text: "Contrast Dim"
                                color: root.previewDim ? Theme.accent : Theme.alpha(Theme.foreground, 0.70)
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.previewDim = !root.previewDim
                            }
                        }
                    }

                    // 16:9 Desktop Preview Area Container
                    Item {
                        id: canvasWrapper
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        Rectangle {
                            id: previewContainer
                            anchors.centerIn: parent
                            width: Math.min(parent.width, parent.height * 16.0 / 9.0)
                            height: width * 9.0 / 16.0
                            radius: 14
                            color: Theme.alpha(Theme.background, 0.85)
                            border.width: 1.5
                            border.color: Theme.alpha(Theme.accent, 0.35)
                            clip: true

                            // Scaled Real Wallpaper
                            Image {
                                id: previewWallpaper
                                anchors.fill: parent
                                source: window.wallpaperPath
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                            }

                            // Non-destructive Contrast Aid Scrim (only when Contrast Dim toggled)
                            Rectangle {
                                anchors.fill: parent
                                color: Qt.rgba(0.03, 0.04, 0.06, root.previewDim ? 0.42 : 0.0)
                                Behavior on color { ColorAnimation { duration: 160 } }
                            }

                            // Alignment Crosshairs & Rule-of-Thirds Guides
                            Item {
                                anchors.fill: parent
                                opacity: root.showGrid ? 0.22 : 0.0
                                Behavior on opacity { NumberAnimation { duration: 150 } }

                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 1; height: parent.height; color: Theme.accent }
                                Rectangle { anchors.verticalCenter: parent.verticalCenter; height: 1; width: parent.width; color: Theme.accent }
                                Rectangle { x: parent.width / 3; width: 1; height: parent.height; color: Theme.alpha(Theme.foreground, 0.35) }
                                Rectangle { x: parent.width * 2 / 3; width: 1; height: parent.height; color: Theme.alpha(Theme.foreground, 0.35) }
                                Rectangle { y: parent.height / 3; height: 1; width: parent.width; color: Theme.alpha(Theme.foreground, 0.35) }
                                Rectangle { y: parent.height * 2 / 3; height: 1; width: parent.width; color: Theme.alpha(Theme.foreground, 0.35) }
                            }

                        // Freeform Interactive Canvas Area
                        Item {
                            id: previewCanvas
                            anchors.fill: parent
                            readonly property real canvasScale: Math.max(0.1, previewCanvas.width / 1920.0)

                            // 1. Clock Widget
                            ResizableDraggableWidget {
                                moduleKey: "clock"
                                title: "Clock"
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.clock) ? root.widgetsConfig.widgets.clock : null
                                visible: cfg ? (cfg.enabled !== false) : false
                                normX: cfg ? cfg.x : 0.50
                                normY: cfg ? cfg.y : 0.28
                                widgetScale: cfg && cfg.scale ? cfg.scale : 1.0
                                previewScale: previewCanvas.canvasScale
                                canvasWidth: previewCanvas.width
                                canvasHeight: previewCanvas.height
                                isSelected: root.selectedWidgetId === "clock"

                                onPositionDropped: function(nx, ny) { root.updateWidgetPosition("clock", nx, ny) }
                                onScaleModified: function(s) { root.updateWidgetScale("clock", s) }
                                onWidgetSelected: function(key) { root.selectedWidgetId = "clock"; root.activeTab = 1 }

                                DesktopClock {
                                    editMode: true
                                    widgetConfig: parent.cfg || ({})
                                }
                            }

                            // 2. Audio Visualizer Widget
                            ResizableDraggableWidget {
                                moduleKey: "visualizer"
                                title: "Visualizer"
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.visualizer) ? root.widgetsConfig.widgets.visualizer : null
                                visible: cfg ? (cfg.enabled !== false) : false
                                normX: cfg ? cfg.x : 0.50
                                normY: cfg ? cfg.y : 0.74
                                widgetScale: cfg && cfg.scale ? cfg.scale : 1.0
                                previewScale: previewCanvas.canvasScale
                                canvasWidth: previewCanvas.width
                                canvasHeight: previewCanvas.height
                                isSelected: root.selectedWidgetId === "visualizer"

                                onPositionDropped: function(nx, ny) { root.updateWidgetPosition("visualizer", nx, ny) }
                                onScaleModified: function(s) { root.updateWidgetScale("visualizer", s) }
                                onWidgetSelected: function(key) { root.selectedWidgetId = "visualizer"; root.activeTab = 1 }

                                DesktopVisualizer {
                                    editMode: true
                                    widgetConfig: parent.cfg || ({})
                                }
                            }

                            // 3. System Monitor Widget
                            ResizableDraggableWidget {
                                moduleKey: "system_monitor"
                                title: "System Monitor"
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.system_monitor) ? root.widgetsConfig.widgets.system_monitor : null
                                visible: cfg ? (cfg.enabled !== false) : false
                                normX: cfg ? cfg.x : 0.84
                                normY: cfg ? cfg.y : 0.34
                                widgetScale: cfg && cfg.scale ? cfg.scale : 1.0
                                previewScale: previewCanvas.canvasScale
                                canvasWidth: previewCanvas.width
                                canvasHeight: previewCanvas.height
                                isSelected: root.selectedWidgetId === "system_monitor"

                                onPositionDropped: function(nx, ny) { root.updateWidgetPosition("system_monitor", nx, ny) }
                                onScaleModified: function(s) { root.updateWidgetScale("system_monitor", s) }
                                onWidgetSelected: function(key) { root.selectedWidgetId = "system_monitor"; root.activeTab = 1 }

                                DesktopSystemMonitor {
                                    editMode: true
                                    widgetConfig: parent.cfg || ({})
                                }
                            }

                            // 4. Audio Player Widget
                            ResizableDraggableWidget {
                                moduleKey: "audio_player"
                                title: "Audio Player"
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.audio_player) ? root.widgetsConfig.widgets.audio_player : null
                                visible: cfg ? (cfg.enabled !== false) : false
                                normX: cfg ? cfg.x : 0.16
                                normY: cfg ? cfg.y : 0.34
                                widgetScale: cfg && cfg.scale ? cfg.scale : 1.0
                                previewScale: previewCanvas.canvasScale
                                canvasWidth: previewCanvas.width
                                canvasHeight: previewCanvas.height
                                isSelected: root.selectedWidgetId === "audio_player"

                                onPositionDropped: function(nx, ny) { root.updateWidgetPosition("audio_player", nx, ny) }
                                onScaleModified: function(s) { root.updateWidgetScale("audio_player", s) }
                                onWidgetSelected: function(key) { root.selectedWidgetId = "audio_player"; root.activeTab = 1 }

                                DesktopAudioPlayer {
                                    editMode: true
                                    widgetConfig: parent.cfg || ({})
                                }
                            }

                            // 5. Weather Forecast Widget
                            ResizableDraggableWidget {
                                moduleKey: "weather"
                                title: "Weather"
                                readonly property var cfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.weather) ? root.widgetsConfig.widgets.weather : null
                                visible: cfg ? (cfg.enabled !== false) : false
                                normX: cfg ? cfg.x : 0.16
                                normY: cfg ? cfg.y : 0.65
                                widgetScale: cfg && cfg.scale ? cfg.scale : 1.0
                                previewScale: previewCanvas.canvasScale
                                canvasWidth: previewCanvas.width
                                canvasHeight: previewCanvas.height
                                isSelected: root.selectedWidgetId === "weather"

                                onPositionDropped: function(nx, ny) { root.updateWidgetPosition("weather", nx, ny) }
                                onScaleModified: function(s) { root.updateWidgetScale("weather", s) }
                                onWidgetSelected: function(key) { root.selectedWidgetId = "weather"; root.activeTab = 1 }

                                DesktopWeather {
                                    editMode: true
                                    widgetConfig: parent.cfg || ({})
                                }
                            }
                        }
                    }
                    }

                    // Bottom Quick Widget Selector Dock (1-click jump & status dots)
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        height: 36
                        radius: 18
                        implicitWidth: quickWidgetDockRow.implicitWidth + 16
                        color: Theme.alpha(Theme.background, 0.72)
                        border.width: 1
                        border.color: Theme.alpha(Theme.accent, 0.22)

                        Row {
                            id: quickWidgetDockRow
                            anchors.centerIn: parent
                            spacing: 4

                            Repeater {
                                model: [
                                    { id: "clock", name: "Clock" },
                                    { id: "visualizer", name: "Visualizer" },
                                    { id: "system_monitor", name: "Monitor" },
                                    { id: "audio_player", name: "Player" },
                                    { id: "weather", name: "Weather" }
                                ]

                                Rectangle {
                                    height: 26
                                    radius: 13
                                    implicitWidth: qwdRow.implicitWidth + 16
                                    readonly property bool isSel: root.selectedWidgetId === modelData.id
                                    readonly property bool isOn: Boolean(root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets[modelData.id] && root.widgetsConfig.widgets[modelData.id].enabled !== false)
                                    color: isSel ? Theme.alpha(Theme.accent, 0.22) : (qwdMouse.containsMouse ? Theme.alpha(Theme.surface, 0.75) : "transparent")
                                    border.width: 1
                                    border.color: isSel ? Theme.accent : "transparent"

                                    Row {
                                        id: qwdRow
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Rectangle {
                                            width: 6; height: 6; radius: 3
                                            anchors.verticalCenter: parent.verticalCenter
                                            color: parent.parent.isOn ? Theme.accent : Theme.alpha(Theme.foreground, 0.25)
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.name
                                            color: parent.parent.isSel ? Theme.foreground : Theme.alpha(Theme.foreground, 0.72)
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: parent.parent.isSel ? Font.DemiBold : Font.Normal
                                        }
                                    }

                                    MouseArea {
                                        id: qwdMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectedWidgetId = modelData.id
                                            root.activeTab = 1
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ═════════════════════════════════════════════════════════════════════
            // RIGHT COLUMN: Widget Library & Customizer Inspector
            // ═════════════════════════════════════════════════════════════════════
            Item {
                Layout.preferredWidth: 386
                Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 12

                // Top Tab Switcher (Library / Properties / Global)
                Rectangle {
                    Layout.fillWidth: true
                    height: 38
                    radius: 12
                    color: Theme.alpha(Theme.background, 0.46)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.07)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4

                        // Tab 0: Library
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 8
                            color: root.activeTab === 0 ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                            border.width: root.activeTab === 0 ? 1 : 0
                            border.color: Theme.alpha(Theme.accent, 0.40)
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 6

                                Image {
                                    width: 13; height: 13
                                    source: root.tabLibrarySvg(root.activeTab === 0)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: "Library"
                                    color: root.activeTab === 0 ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: root.activeTab === 0 ? Font.DemiBold : Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.activeTab = 0
                            }
                        }

                        // Tab 1: Properties
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 8
                            color: root.activeTab === 1 ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                            border.width: root.activeTab === 1 ? 1 : 0
                            border.color: Theme.alpha(Theme.accent, 0.40)
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 6

                                Image {
                                    width: 13; height: 13
                                    source: root.tabCustomizerSvg(root.activeTab === 1)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: "Customizer"
                                    color: root.activeTab === 1 ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: root.activeTab === 1 ? Font.DemiBold : Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.activeTab = 1
                            }
                        }

                        // Tab 2: Global
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 8
                            color: root.activeTab === 2 ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                            border.width: root.activeTab === 2 ? 1 : 0
                            border.color: Theme.alpha(Theme.accent, 0.40)
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 6

                                Image {
                                    width: 13; height: 13
                                    source: root.tabGlobalSvg(root.activeTab === 2)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                Text {
                                    text: "Global"
                                    color: root.activeTab === 2 ? Theme.foreground : Theme.alpha(Theme.foreground, 0.65)
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: root.activeTab === 2 ? Font.DemiBold : Font.Medium
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.activeTab = 2
                            }
                        }
                    }
                }

                // Scrollable Content Inspector
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: inspectorColumn.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: inspectorColumn
                        width: parent.width
                        spacing: 12

                        // ─────────────────────────────────────────────────────
                        // TAB 0: WIDGET LIBRARY
                        // ─────────────────────────────────────────────────────
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            visible: root.activeTab === 0

                            // 1. Clock Card
                            Rectangle {
                                Layout.fillWidth: true
                                height: 72
                                radius: 14
                                color: Theme.alpha(Theme.surface, 0.75)
                                border.width: 1
                                border.color: root.selectedWidgetId === "clock" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Image {
                                        width: 24; height: 24
                                        source: root.clockSvg
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Desktop Clock"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                        }
                                        Text {
                                            text: "Large bold typography, date & greeting"
                                            color: Theme.alpha(Theme.foreground, 0.55)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                        }
                                    }

                                    CapsuleSwitch {
                                        id: swClock
                                        checked: Boolean(root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.clock && root.widgetsConfig.widgets.clock.enabled !== false)
                                        onToggled: {
                                            root.setWidgetEnabled("clock", swClock.checked)
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.rightMargin: 60
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedWidgetId = "clock"
                                        root.activeTab = 1
                                    }
                                }
                            }

                            // 2. Visualizer Card
                            Rectangle {
                                Layout.fillWidth: true
                                height: 72
                                radius: 14
                                color: Theme.alpha(Theme.surface, 0.75)
                                border.width: 1
                                border.color: root.selectedWidgetId === "visualizer" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Image {
                                        width: 24; height: 24
                                        source: root.waveSvg
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Audio Visualizer"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                        }
                                        Text {
                                            text: "CAVA kinetic audio spectrum bars"
                                            color: Theme.alpha(Theme.foreground, 0.55)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                        }
                                    }

                                    CapsuleSwitch {
                                        id: swVisualizer
                                        checked: Boolean(root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.visualizer && root.widgetsConfig.widgets.visualizer.enabled !== false)
                                        onToggled: {
                                            root.setWidgetEnabled("visualizer", swVisualizer.checked)
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.rightMargin: 60
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedWidgetId = "visualizer"
                                        root.activeTab = 1
                                    }
                                }
                            }

                            // 3. System Monitor Card
                            Rectangle {
                                Layout.fillWidth: true
                                height: 72
                                radius: 14
                                color: Theme.alpha(Theme.surface, 0.75)
                                border.width: 1
                                border.color: root.selectedWidgetId === "system_monitor" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Image {
                                        width: 24; height: 24
                                        source: root.cpuSvg
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "System Monitor"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                        }
                                        Text {
                                            text: "CPU, RAM, Usable Storage & Temp gauges"
                                            color: Theme.alpha(Theme.foreground, 0.55)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                        }
                                    }

                                    CapsuleSwitch {
                                        id: swSysMon
                                        checked: Boolean(root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.system_monitor && root.widgetsConfig.widgets.system_monitor.enabled !== false)
                                        onToggled: {
                                            root.setWidgetEnabled("system_monitor", swSysMon.checked)
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.rightMargin: 60
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedWidgetId = "system_monitor"
                                        root.activeTab = 1
                                    }
                                }
                            }

                            // 4. Audio Player Card
                            Rectangle {
                                Layout.fillWidth: true
                                height: 72
                                radius: 14
                                color: Theme.alpha(Theme.surface, 0.75)
                                border.width: 1
                                border.color: root.selectedWidgetId === "audio_player" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Image {
                                        width: 24; height: 24
                                        source: root.musicSvg
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Audio Player"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                        }
                                        Text {
                                            text: "Album artwork, track info & transport controls"
                                            color: Theme.alpha(Theme.foreground, 0.55)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                        }
                                    }

                                    CapsuleSwitch {
                                        id: swAudioPlayer
                                        checked: Boolean(root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.audio_player && root.widgetsConfig.widgets.audio_player.enabled !== false)
                                        onToggled: {
                                            root.setWidgetEnabled("audio_player", swAudioPlayer.checked)
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.rightMargin: 60
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedWidgetId = "audio_player"
                                        root.activeTab = 1
                                    }
                                }
                            }

                            // 5. Weather Forecast Card
                            Rectangle {
                                Layout.fillWidth: true
                                height: 72
                                radius: 14
                                color: Theme.alpha(Theme.surface, 0.75)
                                border.width: 1
                                border.color: root.selectedWidgetId === "weather" ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 12

                                    Image {
                                        width: 24; height: 24
                                        source: root.weatherSvg
                                        Layout.alignment: Qt.AlignVCenter
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Weather Forecast"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                        }
                                        Text {
                                            text: "Live condition icon, temperature, humidity & wind"
                                            color: Theme.alpha(Theme.foreground, 0.55)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                        }
                                    }

                                    CapsuleSwitch {
                                        id: swWeather
                                        checked: Boolean(root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets.weather && root.widgetsConfig.widgets.weather.enabled !== false)
                                        onToggled: {
                                            root.setWidgetEnabled("weather", swWeather.checked)
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.rightMargin: 60
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedWidgetId = "weather"
                                        root.activeTab = 1
                                    }
                                }
                            }
                        }

                        // ─────────────────────────────────────────────────────
                        // TAB 1: PROPERTIES (SELECTED WIDGET CUSTOMIZER)
                        // ─────────────────────────────────────────────────────
                        ColumnLayout {
                            id: customizerTab
                            Layout.fillWidth: true
                            spacing: 12
                            visible: root.activeTab === 1

                            readonly property var activeCfg: (root.widgetsConfig && root.widgetsConfig.widgets && root.widgetsConfig.widgets[root.selectedWidgetId])
                                ? root.widgetsConfig.widgets[root.selectedWidgetId]
                                : null

                            // Header Badge
                            Rectangle {
                                Layout.fillWidth: true
                                height: 38
                                radius: 12
                                color: Theme.alpha(Theme.accent, 0.15)
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.35)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12

                                    Text {
                                        text: (customizerTab.activeCfg ? customizerTab.activeCfg.title : "Widget")
                                        color: Theme.accent
                                        font.family: "Outfit"
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                    }

                                    Item { Layout.fillWidth: true }

                                    Text {
                                        text: "Active"
                                        color: Theme.alpha(Theme.foreground, 0.65)
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                    }
                                }
                            }

                            // 1. Size & Scale Card
                            SettingCard {
                                Layout.fillWidth: true
                                title: "Size & Scale"
                                description: "Resize widget smoothly across desktop"

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: "Scale Factor"
                                            color: Theme.alpha(Theme.foreground, 0.70)
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: ((customizerTab.activeCfg && customizerTab.activeCfg.scale !== undefined) ? customizerTab.activeCfg.scale.toFixed(2) : "1.00") + "x"
                                            color: Theme.accent
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                        }
                                    }

                                    ModernSlider {
                                        Layout.fillWidth: true
                                        from: 0.60
                                        to: 1.80
                                        value: (customizerTab.activeCfg && customizerTab.activeCfg.scale !== undefined) ? customizerTab.activeCfg.scale : 1.0
                                        onMoved: function() {
                                            root.updateWidgetScale(root.selectedWidgetId, value)
                                        }
                                    }

                                    // Quick Preset Scale Pills
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: [
                                                { label: "0.8x", scale: 0.8 },
                                                { label: "1.0x", scale: 1.0 },
                                                { label: "1.2x", scale: 1.2 },
                                                { label: "1.4x", scale: 1.4 }
                                            ]

                                            Rectangle {
                                                Layout.fillWidth: true
                                                height: 24
                                                radius: 12
                                                color: (customizerTab.activeCfg && Math.abs(customizerTab.activeCfg.scale - modelData.scale) < 0.05)
                                                    ? Theme.accent
                                                    : Theme.alpha(Theme.surface, 0.85)
                                                border.width: 1
                                                border.color: Theme.alpha(Theme.foreground, 0.10)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.label
                                                    color: (customizerTab.activeCfg && Math.abs(customizerTab.activeCfg.scale - modelData.scale) < 0.05)
                                                        ? Theme.on_primary
                                                        : Theme.foreground
                                                    font.family: "Outfit"
                                                    font.pixelSize: 10
                                                    font.weight: Font.Medium
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.updateWidgetScale(root.selectedWidgetId, modelData.scale)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Widget Appearance / Background Card
                            SettingCard {
                                Layout.fillWidth: true
                                title: "Widget Appearance"
                                description: "Configure background container surface"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Glass Background Card"
                                            color: Theme.foreground
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Toggle frosted obsidian container frame"
                                            color: Theme.alpha(Theme.foreground, 0.50)
                                            font.family: "Outfit"
                                            font.pixelSize: 9
                                        }
                                    }
                                    CapsuleSwitch {
                                        id: optShowBg
                                        checked: Boolean(!customizerTab.activeCfg || customizerTab.activeCfg.show_background !== false)
                                        onToggled: root.updateWidgetOption(root.selectedWidgetId, "show_background", optShowBg.checked)
                                    }
                                }
                            }

                            // 2. Position Alignment Card
                            SettingCard {
                                Layout.fillWidth: true
                                title: "Quick Alignment"
                                description: "Instantly place widget at key canvas anchors"

                                    Grid {
                                        width: parent.width
                                        columns: 3
                                        spacing: 6

                                        Repeater {
                                            model: [
                                                { label: "Top Left", x: 0.16, y: 0.20 },
                                                { label: "Top Center", x: 0.50, y: 0.20 },
                                                { label: "Top Right", x: 0.84, y: 0.20 },
                                                { label: "Mid Left", x: 0.16, y: 0.50 },
                                                { label: "Center", x: 0.50, y: 0.50 },
                                                { label: "Mid Right", x: 0.84, y: 0.50 },
                                                { label: "Bottom Left", x: 0.16, y: 0.80 },
                                                { label: "Bottom Center", x: 0.50, y: 0.78 },
                                                { label: "Bottom Right", x: 0.84, y: 0.80 }
                                            ]

                                            Rectangle {
                                                width: Math.floor((parent.width - 12) / 3)
                                                height: 28
                                                radius: 8
                                                color: alignMouse.containsMouse ? Theme.alpha(Theme.accent, 0.25) : Theme.alpha(Theme.surface, 0.85)
                                                border.width: 1
                                                border.color: Theme.alpha(Theme.foreground, 0.10)

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: modelData.label
                                                    color: Theme.foreground
                                                    font.family: "Outfit"
                                                    font.pixelSize: 10
                                                    font.weight: Font.Medium
                                                }

                                                MouseArea {
                                                    id: alignMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.updateWidgetPosition(root.selectedWidgetId, modelData.x, modelData.y)
                                                }
                                            }
                                        }
                                    }
                            }

                            // 3. Widget Specific Options Card
                            SettingCard {
                                Layout.fillWidth: true
                                title: "Widget Configuration"
                                description: "Fine-tune display options"

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    // Clock Options
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        visible: root.selectedWidgetId === "clock"

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "24-Hour Format"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optClock24h
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.format_24h)
                                                onToggled: root.updateWidgetOption("clock", "format_24h", optClock24h.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Seconds"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optClockSec
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_seconds)
                                                onToggled: root.updateWidgetOption("clock", "show_seconds", optClockSec.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Date"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optClockDate
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_date !== false)
                                                onToggled: root.updateWidgetOption("clock", "show_date", optClockDate.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Greeting Tag"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optClockGreet
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_greeting !== false)
                                                onToggled: root.updateWidgetOption("clock", "show_greeting", optClockGreet.checked)
                                            }
                                        }

                                        // Clock Editorial Style Preset
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text {
                                                text: "Typography Preset"
                                                color: Theme.foreground
                                                font.family: "Outfit"
                                                font.pixelSize: 11
                                            }
                                            Item { Layout.fillWidth: true }
                                            ModernDropdown {
                                                implicitWidth: 170
                                                implicitHeight: 30
                                                readonly property var keyToLabel: ({
                                                    "editorial_split": "Editorial Split",
                                                    "classic": "Classic",
                                                    "mono_telemetry": "Mono Telemetry",
                                                    "minimal_pill": "Minimal Pill"
                                                })
                                                readonly property var labelToKey: ({
                                                    "Editorial Split": "editorial_split",
                                                    "Classic": "classic",
                                                    "Mono Telemetry": "mono_telemetry",
                                                    "Minimal Pill": "minimal_pill"
                                                })
                                                model: ["Editorial Split", "Classic", "Mono Telemetry", "Minimal Pill"]
                                                currentValue: {
                                                    var p = (customizerTab.activeCfg && customizerTab.activeCfg.preset) ? String(customizerTab.activeCfg.preset) : "editorial_split"
                                                    return keyToLabel[p] || "Editorial Split"
                                                }
                                                onSelected: function(val) {
                                                    root.updateWidgetOption("clock", "preset", labelToKey[val] || "editorial_split")
                                                }
                                            }
                                        }

                                        // Clock Font Family
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text {
                                                text: "Font Family"
                                                color: Theme.foreground
                                                font.family: "Outfit"
                                                font.pixelSize: 11
                                            }
                                            Item { Layout.fillWidth: true }
                                            ModernDropdown {
                                                implicitWidth: 170
                                                implicitHeight: 30
                                                model: ["Outfit", "JetBrainsMono Nerd Font", "Cascadia Code", "DejaVu Sans", "DejaVu Sans Mono"]
                                                currentValue: (customizerTab.activeCfg && customizerTab.activeCfg.font_family) ? customizerTab.activeCfg.font_family : "Outfit"
                                                onSelected: function(val) {
                                                    root.updateWidgetOption("clock", "font_family", val)
                                                }
                                            }
                                        }

                                        // Clock Font Size
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            RowLayout {
                                                Layout.fillWidth: true
                                                Text {
                                                    text: "Clock Font Size"
                                                    color: Theme.foreground
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                }
                                                Item { Layout.fillWidth: true }
                                                Text {
                                                    text: ((customizerTab.activeCfg && customizerTab.activeCfg.font_size !== undefined) ? customizerTab.activeCfg.font_size : 44) + " px"
                                                    color: Theme.accent
                                                    font.family: "Outfit"
                                                    font.pixelSize: 11
                                                    font.weight: Font.Bold
                                                }
                                            }

                                            ModernSlider {
                                                Layout.fillWidth: true
                                                from: 24
                                                to: 72
                                                stepSize: 1
                                                value: (customizerTab.activeCfg && customizerTab.activeCfg.font_size !== undefined) ? customizerTab.activeCfg.font_size : 44
                                                onMoved: function() {
                                                    root.updateWidgetOption("clock", "font_size", Math.round(value))
                                                }
                                            }

                                            // Quick Preset Font Sizes
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Repeater {
                                                    model: [
                                                        { label: "32px", size: 32 },
                                                        { label: "44px", size: 44 },
                                                        { label: "56px", size: 56 },
                                                        { label: "68px", size: 68 }
                                                    ]

                                                    Rectangle {
                                                        Layout.fillWidth: true
                                                        height: 22
                                                        radius: 11
                                                        color: (customizerTab.activeCfg && customizerTab.activeCfg.font_size === modelData.size)
                                                            ? Theme.accent
                                                            : Theme.alpha(Theme.surface, 0.85)
                                                        border.width: 1
                                                        border.color: Theme.alpha(Theme.foreground, 0.10)

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: modelData.label
                                                            color: (customizerTab.activeCfg && customizerTab.activeCfg.font_size === modelData.size)
                                                                ? Theme.on_primary
                                                                : Theme.foreground
                                                            font.family: "Outfit"
                                                            font.pixelSize: 9
                                                            font.weight: Font.Medium
                                                        }

                                                        MouseArea {
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: root.updateWidgetOption("clock", "font_size", modelData.size)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Visualizer Options
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        visible: root.selectedWidgetId === "visualizer"

                                        // Pattern Information Badge
                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: 28
                                            radius: 8
                                            color: Theme.alpha(Theme.accent, 0.12)
                                            border.width: 1
                                            border.color: Theme.alpha(Theme.accent, 0.28)

                                            Row {
                                                anchors.centerIn: parent
                                                spacing: 6

                                                Image {
                                                    width: 13; height: 13
                                                    source: root.waveSvg
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }

                                                Text {
                                                    text: "Harmonic Pattern: aabbccccbbaa"
                                                    color: Theme.accent
                                                    font.family: "Outfit"
                                                    font.pixelSize: 10
                                                    font.weight: Font.Bold
                                                    font.letterSpacing: 0.8
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Spectrum Bar Count"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            Text {
                                                text: ((customizerTab.activeCfg && customizerTab.activeCfg.bar_count !== undefined) ? customizerTab.activeCfg.bar_count : 12) + " Bars"
                                                color: Theme.accent
                                                font.family: "Outfit"
                                                font.pixelSize: 11
                                                font.weight: Font.Bold
                                            }
                                        }

                                        ModernSlider {
                                            Layout.fillWidth: true
                                            from: 12
                                            to: 36
                                            stepSize: 12
                                            value: (customizerTab.activeCfg && customizerTab.activeCfg.bar_count !== undefined) ? customizerTab.activeCfg.bar_count : 12
                                            onMoved: function() {
                                                root.updateWidgetOption("visualizer", "bar_count", Math.round(value))
                                            }
                                        }

                                        // Quick Presets (Multiples of 12)
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Repeater {
                                                model: [
                                                    { label: "12 Bars", count: 12 },
                                                    { label: "24 Bars", count: 24 },
                                                    { label: "36 Bars", count: 36 }
                                                ]

                                                Rectangle {
                                                    Layout.fillWidth: true
                                                    height: 24
                                                    radius: 12
                                                    color: (customizerTab.activeCfg && customizerTab.activeCfg.bar_count === modelData.count)
                                                        ? Theme.accent
                                                        : Theme.alpha(Theme.surface, 0.85)
                                                    border.width: 1
                                                    border.color: Theme.alpha(Theme.foreground, 0.10)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: modelData.label
                                                        color: (customizerTab.activeCfg && customizerTab.activeCfg.bar_count === modelData.count)
                                                            ? Theme.on_primary
                                                            : Theme.foreground
                                                        font.family: "Outfit"
                                                        font.pixelSize: 9
                                                        font.weight: Font.Medium
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.updateWidgetOption("visualizer", "bar_count", modelData.count)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // System Monitor Options
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        visible: root.selectedWidgetId === "system_monitor"

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show CPU Usage"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optSysCpu
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_cpu !== false)
                                                onToggled: root.updateWidgetOption("system_monitor", "show_cpu", optSysCpu.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show RAM Usage"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optSysRam
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_ram !== false)
                                                onToggled: root.updateWidgetOption("system_monitor", "show_ram", optSysRam.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Storage Usage"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optSysDisk
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_disk !== false)
                                                onToggled: root.updateWidgetOption("system_monitor", "show_disk", optSysDisk.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Temperature Badge"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optSysTemp
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_temp !== false)
                                                onToggled: root.updateWidgetOption("system_monitor", "show_temp", optSysTemp.checked)
                                            }
                                        }
                                    }

                                    // Audio Player Options
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        visible: root.selectedWidgetId === "audio_player"

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Spinning Vinyl Record"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optAudioVinyl
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_vinyl !== false)
                                                onToggled: root.updateWidgetOption("audio_player", "show_vinyl", optAudioVinyl.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Mini Audio Waves"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optAudioViz
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.show_visualizer !== false)
                                                onToggled: root.updateWidgetOption("audio_player", "show_visualizer", optAudioViz.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Auto-hide When Idle"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optAudioAutoHide
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.hide_when_idle === true)
                                                onToggled: root.updateWidgetOption("audio_player", "hide_when_idle", optAudioAutoHide.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Compact Mode"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optAudioCompact
                                                checked: Boolean(customizerTab.activeCfg && customizerTab.activeCfg.compact === true)
                                                onToggled: root.updateWidgetOption("audio_player", "compact", optAudioCompact.checked)
                                            }
                                        }
                                    }

                                    // Weather Options
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        visible: root.selectedWidgetId === "weather"

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Use Fahrenheit (°F)"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optWeatherFahr
                                                checked: Boolean(customizerTab.activeCfg && (customizerTab.activeCfg.use_fahrenheit === true || customizerTab.activeCfg.unit === "F"))
                                                onToggled: {
                                                    root.updateWidgetOption("weather", "use_fahrenheit", optWeatherFahr.checked)
                                                    root.updateWidgetOption("weather", "unit", optWeatherFahr.checked ? "F" : "C")
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Location Name"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optWeatherLoc
                                                checked: Boolean(!customizerTab.activeCfg || customizerTab.activeCfg.show_location !== false)
                                                onToggled: root.updateWidgetOption("weather", "show_location", optWeatherLoc.checked)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Show Atmospheric Details"; color: Theme.foreground; font.family: "Outfit"; font.pixelSize: 11 }
                                            Item { Layout.fillWidth: true }
                                            CapsuleSwitch {
                                                id: optWeatherDetails
                                                checked: Boolean(!customizerTab.activeCfg || customizerTab.activeCfg.show_details !== false)
                                                onToggled: root.updateWidgetOption("weather", "show_details", optWeatherDetails.checked)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ─────────────────────────────────────────────────────
                        // TAB 2: GLOBAL DESKTOP WIDGET SETTINGS
                        // ─────────────────────────────────────────────────────
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 12
                            visible: root.activeTab === 2

                            SettingCard {
                                Layout.fillWidth: true
                                title: "Master Toggle"
                                description: "Enable or disable all desktop widgets"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Desktop Widgets Layer"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                    }
                                    Item { Layout.fillWidth: true }
                                    CapsuleSwitch {
                                        id: swMasterWidgets
                                        checked: Boolean(root.widgetsConfig && root.widgetsConfig.enabled !== false)
                                        onToggled: {
                                            var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                                            copy.enabled = swMasterWidgets.checked
                                            root.widgetsConfig = copy
                                            root.isDirty = false
                                            root.saveWidgetsConfig()
                                        }
                                    }
                                }
                            }

                            SettingCard {
                                Layout.fillWidth: true
                                title: "Global Backgrounds"
                                description: "Toggle glass backdrops for all widgets simultaneously"

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "All Widget Glass Frames"
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                    }
                                    Item { Layout.fillWidth: true }
                                    CapsuleSwitch {
                                        id: swGlobalBg
                                        checked: {
                                            if (!root.widgetsConfig || !root.widgetsConfig.widgets) return true
                                            var w = root.widgetsConfig.widgets
                                            for (var k in w) {
                                                if (w[k].show_background === false) return false
                                            }
                                            return true
                                        }
                                        onToggled: {
                                            var copy = JSON.parse(JSON.stringify(root.widgetsConfig))
                                            for (var k in copy.widgets) {
                                                copy.widgets[k].show_background = swGlobalBg.checked
                                            }
                                            root.widgetsConfig = copy
                                            root.isDirty = false
                                            root.saveWidgetsConfig()
                                        }
                                    }
                                }
                            }

                            SettingCard {
                                Layout.fillWidth: true
                                title: "Daemon Management"
                                description: "Control background desktop widget process"

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 32
                                        radius: 16
                                        color: Theme.alpha(Theme.surface, 0.85)
                                        border.width: 1
                                        border.color: Theme.alpha(Theme.foreground, 0.12)

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Restart Desktop Widgets Daemon"
                                            color: Theme.accent
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.saveWidgetsConfig()
                                                daemonRestartProc.running = false
                                                daemonRestartProc.command = ["bash", "-c", "$HOME/.hyprconf/hypr/scripts/sh/qs-widgets.sh --restart"]
                                                daemonRestartProc.running = true
                                            }
                                        }
                                    }
                                }
                            }

                            Process {
                                id: daemonRestartProc
                            }
                        }
                    }
                }
            }
        }
    }
    }

    CanvasPresetsModal {
        id: widgetsPresetsModal
        domain: "widgets"
        modalTitle: "Desktop Widgets Canvas Presets"
        currentConfig: root.widgetsConfig
        onApplyPreset: function(parsed) {
            root.widgetsConfig = parsed
            root.isDirty = false
            root.saveWidgetsConfig()
        }
    }
}
