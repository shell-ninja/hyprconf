import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root

    anchors.fill: parent
    z: 200
    visible: opacity > 0.001
    opacity: isOpen ? 1.0 : 0.0
    enabled: isOpen

    property bool isOpen: false
    property string domain: "lockscreen" // "lockscreen" | "widgets"
    property string modalTitle: "Canvas Presets"
    property var currentConfig: ({})

    property var presetsList: []
    property string statusBanner: ""
    property bool statusError: false

    signal applyPreset(var parsedConfig)
    signal closed()

    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }

    function open() {
        isOpen = true
        root.statusBanner = ""
        root.statusError = false
        exportNameInput.text = root.domain + "-" + Qt.formatDateTime(new Date(), "yyyyMMdd-hhmm")
        refreshPresets()
    }

    function close() {
        isOpen = false
        closed()
    }

    readonly property string listPyScript: "
import json, os, sys
domain = sys.argv[1]
d = os.path.expanduser(f'~/.local/share/hyprconf/presets/{domain}')
os.makedirs(d, exist_ok=True)
items = []
for fn in sorted(os.listdir(d)):
    if not fn.endswith('.json'): continue
    p = os.path.join(d, fn)
    try:
        st = os.stat(p)
        with open(p, 'r', encoding='utf-8') as f:
            data = json.load(f)
        keys_n = len(data.get('widgets', data.get('positions', data))) if isinstance(data, dict) else 0
        items.append({
            'name': fn[:-5],
            'path': p,
            'size': st.st_size,
            'count': keys_n
        })
    except Exception:
        pass
print(json.dumps(items))
"

    Process {
        id: listProc
        onStdoutChanged: {}
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || !text.trim()) return
                try {
                    root.presetsList = JSON.parse(text.trim())
                } catch(e) {}
            }
        }
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            onTextChanged: {
                if (!text || !text.trim()) return
                try {
                    var res = JSON.parse(text.trim())
                    root.statusError = !Boolean(res.ok)
                    root.statusBanner = res.msg || ""
                    if (res.ok && res.config) {
                        root.applyPreset(res.config)
                    }
                    if (res.ok && res.refresh) {
                        root.refreshPresets()
                    }
                } catch(e) {}
            }
        }
    }

    function refreshPresets() {
        listProc.running = false
        listProc.command = ["python3", "-c", root.listPyScript, root.domain]
        listProc.running = true
    }

    function exportCurrentPreset(rawName) {
        var name = (rawName || "").trim()
        if (!name) name = root.domain + "-preset"
        var py = "import json, os, re, sys\n" +
                 "domain, raw_name, payload = sys.argv[1], sys.argv[2], sys.argv[3]\n" +
                 "slug = re.sub(r'[^A-Za-z0-9._-]+', '-', raw_name).strip('-') or 'preset'\n" +
                 "d = os.path.expanduser(f'~/.local/share/hyprconf/presets/{domain}')\n" +
                 "os.makedirs(d, exist_ok=True)\n" +
                 "p = os.path.join(d, f'{slug}.json')\n" +
                 "data = json.loads(payload)\n" +
                 "with open(p, 'w', encoding='utf-8') as f: json.dump(data, f, indent=2)\n" +
                 "print(json.dumps({'ok': True, 'refresh': True, 'msg': f'Exported {slug}.json'}))\n"
        actionProc.running = false
        actionProc.command = ["python3", "-c", py, root.domain, name, JSON.stringify(root.currentConfig || {})]
        actionProc.running = true
    }

    function importPresetFile(filePath) {
        var fp = (filePath || "").trim()
        if (!fp) return
        var py = "import json, os, sys\n" +
                 "domain, raw_path = sys.argv[1], os.path.expanduser(sys.argv[2])\n" +
                 "if not os.path.exists(raw_path):\n" +
                 "    print(json.dumps({'ok': False, 'msg': 'File not found: ' + raw_path})); sys.exit(0)\n" +
                 "with open(raw_path, 'r', encoding='utf-8') as f: data = json.load(f)\n" +
                 "if not isinstance(data, dict):\n" +
                 "    print(json.dumps({'ok': False, 'msg': 'Invalid JSON object'})); sys.exit(0)\n" +
                 "if domain == 'widgets' and 'widgets' not in data:\n" +
                 "    print(json.dumps({'ok': False, 'msg': 'Not a valid widgets preset JSON'})); sys.exit(0)\n" +
                 "if domain == 'lockscreen' and ('positions' not in data and 'clock' not in data):\n" +
                 "    print(json.dumps({'ok': False, 'msg': 'Not a valid lockscreen preset JSON'})); sys.exit(0)\n" +
                 "print(json.dumps({'ok': True, 'config': data, 'msg': 'Applied ' + os.path.basename(raw_path)}))\n"
        actionProc.running = false
        actionProc.command = ["python3", "-c", py, root.domain, fp]
        actionProc.running = true
    }

    function deletePresetFile(filePath) {
        var py = "import json, os, sys\n" +
                 "p = os.path.expanduser(sys.argv[1])\n" +
                 "if os.path.exists(p): os.remove(p)\n" +
                 "print(json.dumps({'ok': True, 'refresh': True, 'msg': 'Deleted ' + os.path.basename(p)}))\n"
        actionProc.running = false
        actionProc.command = ["python3", "-c", py, filePath]
        actionProc.running = true
    }

    // Scrim backdrop
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha("#000000", 0.58)

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // Centered Obsidian HUD Dialog Card
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(560, parent.width - 48)
        height: Math.min(480, parent.height - 48)
        radius: 16
        color: Theme.alpha(Theme.surface, 0.98)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.40)
        clip: true

        MouseArea { anchors.fill: parent } // eat backdrop clicks inside card

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Column {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: root.modalTitle
                        font.family: "Outfit"
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.foreground
                    }
                    Text {
                        text: "Templates stored in ~/.local/share/hyprconf/presets/" + root.domain + "/"
                        font.family: "JetBrains Mono"
                        font.pixelSize: 10
                        color: Theme.muted
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: closeMouse.containsMouse ? Theme.alpha(Theme.error, 0.22) : Theme.alpha(Theme.foreground, 0.08)
                    border.width: 1
                    border.color: closeMouse.containsMouse ? Theme.alpha(Theme.error, 0.50) : Theme.alpha(Theme.foreground, 0.12)
                    Text { anchors.centerIn: parent; text: "×"; font.family: "Outfit"; font.pixelSize: 15; color: Theme.foreground }
                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.close()
                    }
                }
            }

            // Export Current Layout Row
            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: 10
                color: Theme.alpha(Theme.background, 0.50)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 8

                    TextInput {
                        id: exportNameInput
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        font.family: "Outfit"
                        font.pixelSize: 12
                        color: Theme.foreground
                        selectByMouse: true
                        clip: true
                        verticalAlignment: TextInput.AlignVCenter
                        onAccepted: root.exportCurrentPreset(text)

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Preset name (e.g. cyber-minimal)..."
                            font.family: "Outfit"
                            font.pixelSize: 12
                            color: Theme.alpha(Theme.foreground, 0.35)
                            visible: exportNameInput.text.length === 0
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: expTxt.implicitWidth + 22
                        radius: 8
                        color: expMouse.containsMouse ? Theme.alpha(Theme.accent, 0.26) : Theme.alpha(Theme.accent, 0.16)
                        border.width: 1
                        border.color: Theme.accent
                        Text {
                            id: expTxt
                            anchors.centerIn: parent
                            text: "Export Current"
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.accent
                        }
                        MouseArea {
                            id: expMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.exportCurrentPreset(exportNameInput.text)
                        }
                    }
                }
            }

            // Saved Presets List
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: Theme.alpha(Theme.background, 0.42)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)
                clip: true

                Text {
                    anchors.centerIn: parent
                    visible: root.presetsList.length === 0
                    text: "No saved templates yet. Export your current layout above."
                    font.family: "Outfit"
                    font.pixelSize: 12
                    color: Theme.muted
                }

                ListView {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.presetsList

                    delegate: Rectangle {
                        width: ListView.view.width
                        height: 46
                        radius: 10
                        color: itemMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.08) : Theme.alpha(Theme.surface, 0.55)
                        border.width: 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 8

                            Column {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    text: modelData.name + ".json"
                                    font.family: "Outfit"
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: Theme.foreground
                                    elide: Text.ElideRight
                                    width: parent.width
                                }
                                Text {
                                    text: modelData.count + " entries · " + Math.max(1, Math.round(modelData.size / 1024)) + " KB"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 9
                                    color: Theme.muted
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 26
                                Layout.preferredWidth: copyPTxt.implicitWidth + 14
                                radius: 7
                                color: Theme.alpha(Theme.background, 0.55)
                                border.width: 1
                                border.color: Theme.alpha(Theme.foreground, 0.14)
                                Text { id: copyPTxt; anchors.centerIn: parent; text: "Copy Path"; font.family: "Outfit"; font.pixelSize: 10; color: Theme.alpha(Theme.foreground, 0.80) }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["wl-copy", modelData.path])
                                        root.statusError = false
                                        root.statusBanner = "Copied path to clipboard"
                                    }
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 26
                                Layout.preferredWidth: delPTxt.implicitWidth + 14
                                radius: 7
                                color: Theme.alpha("#ef4444", 0.14)
                                border.width: 1
                                border.color: Theme.alpha("#ef4444", 0.35)
                                Text { id: delPTxt; anchors.centerIn: parent; text: "Delete"; font.family: "Outfit"; font.pixelSize: 10; color: "#ef4444" }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.deletePresetFile(modelData.path)
                                }
                            }

                            Rectangle {
                                Layout.preferredHeight: 26
                                Layout.preferredWidth: appPTxt.implicitWidth + 18
                                radius: 7
                                color: Theme.alpha(Theme.accent, 0.18)
                                border.width: 1
                                border.color: Theme.accent
                                Text { id: appPTxt; anchors.centerIn: parent; text: "Load"; font.family: "Outfit"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.accent }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.importPresetFile(modelData.path)
                                }
                            }
                        }

                        MouseArea { id: itemMouse; anchors.fill: parent; hoverEnabled: true; z: -1 }
                    }
                }
            }

            // Import From External Path Row
            Rectangle {
                Layout.fillWidth: true
                height: 44
                radius: 10
                color: Theme.alpha(Theme.background, 0.50)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.10)

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 8

                    TextInput {
                        id: importPathInput
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        font.family: "JetBrains Mono"
                        font.pixelSize: 11
                        color: Theme.foreground
                        selectByMouse: true
                        clip: true
                        verticalAlignment: TextInput.AlignVCenter
                        onAccepted: root.importPresetFile(text)

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: "Import JSON file path (e.g. ~/Downloads/preset.json)..."
                            font.family: "Outfit"
                            font.pixelSize: 11
                            color: Theme.alpha(Theme.foreground, 0.35)
                            visible: importPathInput.text.length === 0
                        }
                    }

                    Rectangle {
                        Layout.preferredHeight: 30
                        Layout.preferredWidth: impTxt.implicitWidth + 22
                        radius: 8
                        color: Theme.alpha(Theme.primary, 0.16)
                        border.width: 1
                        border.color: Theme.primary
                        Text { id: impTxt; anchors.centerIn: parent; text: "Import File"; font.family: "Outfit"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.primary }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.importPresetFile(importPathInput.text)
                        }
                    }
                }
            }

            // Feedback Status Banner
            Text {
                visible: root.statusBanner.length > 0
                text: root.statusBanner
                font.family: "Outfit"
                font.pixelSize: 11
                font.weight: Font.Medium
                color: root.statusError ? "#ef4444" : Theme.accent
            }
        }
    }
}
