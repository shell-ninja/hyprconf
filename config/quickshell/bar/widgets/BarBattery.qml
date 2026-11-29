import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

Pill {
    id: rootPill
    clickable: true
    hPad: 8
    spacing: 6

    readonly property var settings: (typeof bar !== "undefined" && bar && bar.widgetSettings && bar.widgetSettings.battery) ? bar.widgetSettings.battery : ({})
    readonly property bool showPercent: settings.show_percent !== false
    readonly property bool showOnDesktop: settings.show_on_desktop !== false

    property bool hasBattery: false
    property bool batHasSysfs: false
    property real batteryPct: -1
    property string batteryStatus: "Discharging"
    property bool isCharging: {
        var s = (batteryStatus || "").toLowerCase().trim()
        return s === "charging" || (s.indexOf("charging") !== -1 && s.indexOf("dis") === -1 && s.indexOf("not") === -1)
    }

    readonly property bool isCritical: !isCharging && batteryPct < 15 && batteryPct >= 0
    readonly property string formattedPct: {
        if (rootPill.batteryPct < 0) return "0%"
        if (rootPill.batteryPct >= 99.95) return "100%"
        if (rootPill.batteryPct <= 0.05) return "0%"
        return (Math.round(rootPill.batteryPct * 10) / 10).toFixed(1) + "%"
    }

    readonly property color stageColor: {
        if (!rootPill.hasBattery) return Theme.accent
        if (rootPill.isCharging) return "#10b981"
        if (rootPill.batteryPct >= 70) return "#10b981"
        if (rootPill.batteryPct >= 30) return "#06b6d4"
        if (rootPill.batteryPct >= 15) return "#f59e0b"
        return "#ef4444"
    }

    readonly property bool widgetActive: rootPill.hasBattery || rootPill.showOnDesktop
    visible: widgetActive
    implicitWidth: widgetActive ? (rowContent.implicitWidth + hPad * 2) : 0

    readonly property string homeDir: Quickshell.env("HOME") || ("/home/" + (Quickshell.env("USER") || ""))
    property bool batDetectedDone: false
    property bool hasMockBattery: false

    function applyBatteryObj(d, fromMock) {
        if (!d || d.has_battery === undefined) return false
        if (fromMock) rootPill.hasMockBattery = true
        rootPill.hasBattery = Boolean(d.has_battery)
        if (d.has_sysfs !== undefined) rootPill.batHasSysfs = Boolean(d.has_sysfs)
        var pctVal = parseFloat(d.percent)
        rootPill.batteryPct = (!isNaN(pctVal) && pctVal >= 0) ? Math.max(0, Math.min(100, pctVal)) : -1
        rootPill.batteryStatus = d.status || "Discharging"
        return true
    }

    function clearMockBatteryState() {
        if (rootPill.hasMockBattery) {
            rootPill.hasMockBattery = false
            rootPill.hasBattery = false
            rootPill.batteryPct = -1
            if (!batDetectProc.running) batDetectProc.running = true
        }
    }

    FileView {
        id: mockBatView1
        path: rootPill.homeDir + "/.local/share/hyprconf/.cache/mock_battery.json"
        watchChanges: true
        onLoaded: {
            try {
                if (text().trim()) rootPill.applyBatteryObj(JSON.parse(text().trim()), true)
                else rootPill.clearMockBatteryState()
            } catch(e) {}
        }
        onLoadFailed: rootPill.clearMockBatteryState()
        onFileChanged: reload()
    }

    FileView {
        id: mockBatView2
        path: rootPill.homeDir + "/.hyprconf/hypr/.cache/mock_battery.json"
        watchChanges: true
        onLoaded: {
            try {
                if (!mockBatView1.loaded && text().trim()) rootPill.applyBatteryObj(JSON.parse(text().trim()), true)
                else if (!mockBatView1.loaded) rootPill.clearMockBatteryState()
            } catch(e) {}
        }
        onLoadFailed: {
            if (!mockBatView1.loaded) rootPill.clearMockBatteryState()
        }
        onFileChanged: reload()
    }

    // One-shot startup detection (sysfs + UPower + DMI laptop chassis, 0 overhead on desktops afterwards)
    Process {
        id: batDetectProc
        command: ["python3", rootPill.homeDir + "/.hyprconf/hypr/scripts/py/island-battery.py"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                rootPill.batDetectedDone = true
                if (rootPill.hasMockBattery) return
                try {
                    if (text && text.trim().length > 0) {
                        rootPill.applyBatteryObj(JSON.parse(text.trim()), false)
                    }
                } catch(e) {}
            }
        }
    }

    // Fast sysfs precision energy/charge polling (~1ms, only on laptops with sysfs)
    Process {
        id: batSysfsProc
        command: [
            "sh", "-c",
            "awk '" +
            "BEGIN{en=0;ef=0;cn=0;cf=0;cs=0;nc=0;st=\"\";chg=0; " +
            "for(i=1;i<ARGC;i++){d=ARGV[i]; " +
            "if((getline t<(d\"/type\"))<=0){continue} close(d\"/type\"); if(tolower(t)!=\"battery\")continue; " +
            "sc=\"\"; if((getline sc<(d\"/scope\"))>0){close(d\"/scope\")} if(tolower(sc)==\"device\")continue; " +
            "s=\"\"; if((getline s<(d\"/status\"))>0){close(d\"/status\"); if(st==\"\")st=s; if(tolower(s)~/charging/ && tolower(s)!~/dis|not/){st=s;chg=1}} " +
            "v1=\"\";v2=\"\"; if((getline v1<(d\"/energy_now\"))>0){close(d\"/energy_now\"); if((getline v2<(d\"/energy_full\"))<=0 || v2+0<=0){close(d\"/energy_full\"); if((getline v2<(d\"/energy_full_design\"))>0)close(d\"/energy_full_design\")} else {close(d\"/energy_full\")} if(v2+0>0){en+=v1+0;ef+=v2+0}} " +
            "c1=\"\";c2=\"\"; if((getline c1<(d\"/charge_now\"))>0){close(d\"/charge_now\"); if((getline c2<(d\"/charge_full\"))<=0 || c2+0<=0){close(d\"/charge_full\"); if((getline c2<(d\"/charge_full_design\"))>0)close(d\"/charge_full_design\")} else {close(d\"/charge_full\")} if(c2+0>0){cn+=c1+0;cf+=c2+0}} " +
            "cp=\"\"; if((getline cp<(d\"/capacity\"))>0){close(d\"/capacity\"); cs+=cp+0; nc++} " +
            "} " +
            "pct=-1; if(ef>0)pct=(en/ef)*100; else if(cf>0)pct=(cn/cf)*100; else if(nc>0)pct=cs/nc; " +
            "if(pct>100)pct=100; if(pct<0 && nc==0){printf \"-1|None|0\\n\"} else {if(pct<0)pct=0; if(st==\"\")st=\"Discharging\"; printf \"%.2f|%s|%d\\n\",pct,st,chg} " +
            "exit}' /sys/class/power_supply/*"
        ]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (rootPill.hasMockBattery) return
                var parts = (text || "").trim().split("|")
                if (parts.length >= 3) {
                    var pct = parseFloat(parts[0])
                    if (!isNaN(pct) && pct >= 0) {
                        rootPill.hasBattery = true
                        rootPill.batteryPct = Math.max(0, Math.min(100, pct))
                        rootPill.batteryStatus = parts[1] || "Discharging"
                    }
                }
            }
        }
    }

    Timer {
        interval: 10000
        running: rootPill.batDetectedDone && rootPill.hasBattery && !rootPill.hasMockBattery
        repeat: true
        onTriggered: {
            if (rootPill.batHasSysfs && !batSysfsProc.running) {
                batSysfsProc.running = true
            } else if (!rootPill.batHasSysfs && !batDetectProc.running) {
                batDetectProc.running = true
            }
        }
    }

    RowLayout {
        id: rowContent
        spacing: 6
        Layout.alignment: Qt.AlignVCenter

        // Vector Battery Icon
        Item {
            Layout.preferredWidth: rootPill.hasBattery ? 22 : 14
            Layout.preferredHeight: 14
            Layout.alignment: Qt.AlignVCenter

            // Desktop AC Power Plug / Bolt Icon
            SvgIcon {
                anchors.centerIn: parent
                size: 13
                name: "bolt"
                color: Theme.accent
                visible: !rootPill.hasBattery
            }

            // Battery Body
            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 19
                height: 12
                radius: 3
                color: "transparent"
                border.color: rootPill.stageColor
                border.width: 1.4
                visible: rootPill.hasBattery

                // Fill Bar (Discharging)
                Rectangle {
                    x: 2; y: 2
                    height: 8
                    radius: 1.5
                    color: rootPill.stageColor
                    visible: !rootPill.isCharging
                    width: Math.max(1.5, Math.min(15, (15.0 * Math.max(0, Math.min(100, rootPill.batteryPct))) / 100.0))

                    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 200 } }
                }

                // Bolt Icon (Charging)
                SvgIcon {
                    anchors.centerIn: parent
                    size: 8
                    name: "zap"
                    color: rootPill.stageColor
                    visible: rootPill.isCharging
                }
            }

            // Battery Tip (Nub)
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 2.2
                height: 5
                radius: 0.8
                color: rootPill.stageColor
                visible: rootPill.hasBattery
            }
        }

        // Percentage / Status Text
        Text {
            visible: rootPill.hasBattery ? rootPill.showPercent : true
            text: rootPill.hasBattery ? rootPill.formattedPct : "AC"
            color: rootPill.hovered ? Theme.accent : rootPill.stageColor
            font.family: "Outfit"
            font.pixelSize: 11
            font.weight: Font.Bold
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    onClicked: {
        if (typeof bar !== "undefined" && bar) {
            bar.togglePower()
        }
    }
}
