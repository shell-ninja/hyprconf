import QtQuick
import "."
import "widgets"

Item {
    id: root
    property string widgetId: ""
    property string zone: "start"

    readonly property bool isItemVisible: Boolean(
        loader.status === Loader.Ready
        && loader.item
        && (loader.item.widgetActive !== undefined ? loader.item.widgetActive : true)
    )

    implicitWidth: isItemVisible ? loader.item.implicitWidth : 0
    implicitHeight: isItemVisible ? loader.item.implicitHeight : (typeof bar !== "undefined" && bar ? bar.barH : 36)
    visible: isItemVisible

    Loader {
        id: loader
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: {
            switch (root.widgetId) {
                case "launcher": return compLauncher
                case "tray": return compTray
                case "workspaces": return compWorkspaces
                case "weather": return compWeather
                case "power_profile": return compPowerProfile
                case "media": return compMedia
                case "clock": return compClock
                case "notification": return compNotification
                case "pkg_update": return compPkgUpdate
                case "quick_toggles": return compQuickToggles
                case "caffeine": return compCaffeine
                case "nightlight": return compNightlight
                case "clipboard": return compClipboard
                case "system_info": return compSystemInfo
                case "volume": return compVolume
                case "power": return compPower
                case "battery": return compBattery
                case "bluetooth": return compBluetooth
                case "recorder": return compRecorder
                case "network": return compNetwork
                case "active_window": return compActiveWindow
                case "visualizer": return compVisualizer
                case "dnd": return compDnd
                case "media_downloader": return compMediaDownloader
                default: return null
            }
        }
    }

    Component { id: compLauncher; BarLauncher {} }
    Component { id: compTray; BarTray {} }
    Component { id: compWorkspaces; BarWorkspaces {} }
    Component { id: compWeather; BarWeather {} }
    Component { id: compPowerProfile; BarPowerProfile {} }
    Component { id: compMedia; BarMedia {} }
    Component { id: compClock; BarClock {} }
    Component { id: compNotification; BarNotification {} }
    Component { id: compPkgUpdate; BarPkgUpdate {} }
    Component { id: compQuickToggles; BarQuickToggles {} }
    Component { id: compCaffeine; BarCaffeine {} }
    Component { id: compNightlight; BarNightlight {} }
    Component { id: compClipboard; BarClipboard {} }
    Component { id: compSystemInfo; BarSystemInfo {} }
    Component { id: compVolume; BarVolume {} }
    Component { id: compPower; BarPower {} }
    Component { id: compBattery; BarBattery {} }
    Component { id: compBluetooth; BarBluetooth {} }
    Component { id: compRecorder; BarRecorder {} }
    Component { id: compNetwork; BarNetwork {} }
    Component { id: compActiveWindow; BarActiveWindow {} }
    Component { id: compVisualizer; BarVisualizer {} }
    Component { id: compDnd; BarDnd {} }
    Component { id: compMediaDownloader; BarMediaDownloader {} }
}

