//@ pragma Env QS_NO_RELOAD_POPUP=1

// Perimeter Island — standalone Quickshell configuration.
//
// Run with:
//   quickshell -c island-train
//
// Toggle the journey with a click, or over IPC:
//   qs ipc -c island-train call perimeterIsland togglePosition
//
// The window covers the entire monitor with a click-through Wayland input
// mask, so the droplet is free to travel around the whole bezel.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "."

ShellRoot {
    PanelWindow {
        id: overlay

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        screen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null

        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: -1

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-island-train"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        // Only the resting island is interactive. While it is in flight the
        // mask is empty, so every click passes straight through to the desktop.
        // The mask follows the new resting geometry automatically after the
        // settle and content fade-in finish.
        mask: Region {
            item: (island.traveling || island.contentOpacity < 0.99) ? null : island
        }

        DynamicIsland {
            id: island
            screenWidth: overlay.width
            screenHeight: overlay.height
        }

        IpcHandler {
            target: "perimeterIsland"

            function togglePosition() {
                island.togglePosition()
            }

            function travelToTop() {
                island.travelTo(false)
            }

            function travelToBottom() {
                island.travelTo(true)
            }

            function setPosition(position: string) {
                if (position === "top") island.travelTo(false)
                else if (position === "bottom") island.travelTo(true)
            }

            function position(): string {
                return island.isBottom ? "bottom" : "top"
            }

            function setCorner(side: string) {
                Config.travelRight = (side !== "left")
            }

            function corner(): string {
                return Config.travelRight ? "right" : "left"
            }

            function state(): string {
                return JSON.stringify({
                    position: island.isBottom ? "bottom" : "top",
                    traveling: island.traveling,
                    x: Math.round(island.x),
                    y: Math.round(island.y),
                    width: Math.round(island.width),
                    height: Math.round(island.height),
                    radius: Math.round(island.radius * 10) / 10,
                    contentOpacity: Math.round(island.contentOpacity * 100) / 100
                })
            }

            function quit() {
                Qt.quit()
            }
        }
    }
}
