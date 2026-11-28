pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : (Quickshell.env("USER") ? ("/home/" + Quickshell.env("USER")) : "/home")
    }
    readonly property string configPath: root.homeDir + "/.local/share/hyprconf/spotlight.json"

    property bool hyprWindows: true
    property bool qsElements: true

    function _parseConfig(raw) {
        if (!raw || !raw.trim()) return
        try {
            var cfg = JSON.parse(raw.trim())
            if (cfg && typeof cfg === "object") {
                if (cfg.hypr_windows !== undefined) root.hyprWindows = Boolean(cfg.hypr_windows)
                if (cfg.qs_elements !== undefined) root.qsElements = Boolean(cfg.qs_elements)
            }
        } catch (e) {}
    }

    readonly property FileView _watcher: FileView {
        path: root.configPath
        watchChanges: true
        onLoaded: root._parseConfig(text())
        onFileChanged: reload()
    }
}
