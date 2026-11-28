import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.Polkit
import QtQuick
import "./dock_mod" as DockMod
import "./widgets_mod" as WidgetsMod
import "./island_mod" as IslandMod
import "./effects_mod" as Effects

ShellRoot {
    DockMod.DockLayer {}
    WidgetsMod.DesktopWidgetsLayer {}
    Effects.WindowSpotlightLayer {}
    IslandMod.WallpaperFx {}

    // Native Polkit Agent parity for Top Bar mode
    PolkitAgent {
        id: barPolkitAgent
        onAuthenticationRequestStarted: {
            polkitOverlay.polkitOpen = true
            barPolkitView.focusInput()
        }
        onIsActiveChanged: {
            if (!isActive) polkitOverlay.polkitOpen = false
        }
    }

    PanelWindow {
        id: polkitOverlay
        property bool polkitOpen: false
        visible: polkitOpen || barPolkitAgent.isActive
        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        anchors {
            top: false
            bottom: false
            left: false
            right: false
        }
        implicitWidth: 520
        implicitHeight: 370
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "bar-polkit"
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        IslandMod.PolkitView {
            id: barPolkitView
            anchors.fill: parent
            active: polkitOverlay.visible
            flow: barPolkitAgent.flow
            onCloseRequested: polkitOverlay.polkitOpen = false
        }
    }

    Process {
        id: pkgNotifyOnceProc
        command: ["python3", (Quickshell.env("HOME") || "/home") + "/.hyprconf/hypr/scripts/py/pkgupdate-notifier.py", "--once"]
    }
    Timer {
        id: pkgBootTimer
        interval: 90000
        running: true
        repeat: false
        onTriggered: if (!pkgNotifyOnceProc.running) pkgNotifyOnceProc.running = true
    }
    Timer {
        id: pkgPeriodicTimer
        interval: 18000000
        running: true
        repeat: true
        onTriggered: if (!pkgNotifyOnceProc.running) pkgNotifyOnceProc.running = true
    }

    component Reserve: PanelWindow {
        property string side: "top"
        property int zone: 44

        anchors {
            top: side !== "bottom"
            bottom: side !== "top"
            left: side !== "right"
            right: side !== "left"
        }
        implicitWidth: 1
        implicitHeight: 1
        exclusiveZone: visible ? zone : 0
        color: "transparent"
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "bar-zone"
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: scope
            required property var modelData

            Bar {
                id: mainBar
                screen: scope.modelData
            }

            Reserve {
                screen: scope.modelData
                side: "top"
                zone: (mainBar.capsuleStyle === "glass") ? mainBar.barH : mainBar.totalBarHeight
            }

            Reserve {
                screen: scope.modelData
                side: "left"
                zone: mainBar.frameThickness
                visible: mainBar.hasScreenFrame
            }
            Reserve {
                screen: scope.modelData
                side: "right"
                zone: mainBar.frameThickness
                visible: mainBar.hasScreenFrame
            }
            Reserve {
                screen: scope.modelData
                side: "bottom"
                zone: mainBar.frameThickness
                visible: mainBar.hasScreenFrame
            }
        }
    }
}
