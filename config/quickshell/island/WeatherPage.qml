import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "."

Item {
    id: root

    implicitWidth: root.popupMode ? 440 : 444
    implicitHeight: root.popupMode ? 458 : 496

    property bool active: false
    property bool popupMode: false
    signal backClicked()
    signal navigateToControl()
    signal pageDotClicked(int pageIndex)
    signal weatherUpdated()

    readonly property string userName: {
        var u = Quickshell.env("USER")
        return (u && u.length > 0) ? u : "user"
    }

    readonly property string homeDir: {
        var h = Quickshell.env("HOME")
        return (h && h.length > 0) ? h : ("/home/" + root.userName)
    }

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    // ── VECTOR ICONS (STRICTLY NO EMOJIS) ────────────────────────────────────
    readonly property string arrowLeftSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="19" y1="12" x2="5" y2="12"/><polyline points="12 19 5 12 12 5"/></svg>')
    readonly property string arrowRightSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><line x1="5" y1="12" x2="19" y2="12"/><polyline points="12 5 19 12 12 19"/></svg>')
    readonly property string refreshSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.foreground + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.5 2v6h-6M2.5 22v-6h6M2 11.5a10 10 0 0 1 18.8-4.3M22 12.5a10 10 0 0 1-18.8 4.2"/></svg>')
    readonly property string pinSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/></svg>')
    readonly property string editSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.alpha(Theme.foreground, 0.72) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg>')
    readonly property string calendarSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg>')
    readonly property string dropletSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2.69l5.66 5.66a8 8 0 1 1-11.31 0z"/></svg>')
    readonly property string windSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#06b6d4" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9.59 4.59A2 2 0 1 1 11 8H2m10.59 11.41A2 2 0 1 0 14 16H2m15.73-8.27A2.5 2.5 0 1 1 19.5 12H2"/></svg>')
    readonly property string uvSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M4.93 4.93l1.41 1.41m11.32 11.32l1.41 1.41M2 12h2m16 0h2M4.93 19.07l1.41-1.41m11.32-11.32l1.41-1.41"/></svg>')
    readonly property string pressureSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.primary + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M12 6v6l3 3"/></svg>')

    // Weather condition icons
    readonly property string sunSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>')
    readonly property string moonSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>')
    readonly property string cloudSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z"/></svg>')
    readonly property string cloudSunSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v2"/><path d="M4.93 4.93l1.41 1.41"/><path d="M20 12h2"/><path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9z"/></svg>')
    readonly property string rainSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="16" y1="13" x2="16" y2="21"/><line x1="8" y1="13" x2="8" y2="21"/><line x1="12" y1="15" x2="12" y2="23"/><path d="M20 16.58A5 5 0 0 0 18 7h-1.26A8 8 0 1 0 4 15.25"/></svg>')
    readonly property string drizzleSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 16.58A5 5 0 0 0 18 7h-1.26A8 8 0 1 0 4 15.25"/><line x1="8" y1="18" x2="8.01" y2="18"/><line x1="12" y1="18" x2="12.01" y2="18"/><line x1="16" y1="18" x2="16.01" y2="18"/></svg>')
    readonly property string snowSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#e2e8f0" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 17.58A5 5 0 0 0 18 8h-1.26A8 8 0 1 0 4 16.25"/><circle cx="8" cy="18" r="1"/><circle cx="12" cy="20" r="1"/><circle cx="16" cy="18" r="1"/></svg>')
    readonly property string thunderSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M19 16.9A5 5 0 0 0 18 7h-1.26a8 8 0 1 0-11.62 9"/><polyline points="13 11 9 17 15 17 11 23"/></svg>')
    readonly property string fogSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.alpha(Theme.foreground, 0.6) + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="3" y1="7" x2="21" y2="7"/><line x1="5" y1="12" x2="19" y2="12"/><line x1="3" y1="17" x2="21" y2="17"/></svg>')

    function getConditionIcon(category, code, isDay) {
        var cat = (category || "").toLowerCase()
        if (cat.indexOf("thunder") !== -1 || cat.indexOf("storm") !== -1) return root.thunderSvg
        if (cat.indexOf("snow") !== -1 || cat.indexOf("ice") !== -1) return root.snowSvg
        if (cat.indexOf("rain") !== -1) return root.rainSvg
        if (cat.indexOf("drizzle") !== -1) return root.drizzleSvg
        if (cat.indexOf("fog") !== -1 || cat.indexOf("mist") !== -1 || cat.indexOf("haze") !== -1) return root.fogSvg
        if (cat.indexOf("cloud") !== -1) {
            if (code === "1" || code === "2") return isDay ? root.cloudSunSvg : root.cloudSvg
            return root.cloudSvg
        }
        if (cat.indexOf("sun") !== -1 || cat.indexOf("clear") !== -1) {
            return (isDay === false) ? root.moonSvg : root.sunSvg
        }
        return root.cloudSvg
    }

    // ── WEATHER STATE ────────────────────────────────────────────────────────
    property bool useFahrenheit: false
    property string location: "Loading..."
    property string currentTempC: "--"
    property string currentTempF: "--"
    property string feelsLikeC: "--"
    property string feelsLikeF: "--"
    property string conditionText: "Loading weather..."
    property string weatherCategory: "sunny"
    property string weatherCode: "0"
    property bool isDay: true
    property string humidity: "--"
    property string windSpeed: "--"
    property string windDir: "N"
    property string pressure: "1013"
    property string uvIndex: "--"
    property string sunrise: "--"
    property string sunset: "--"
    property var forecast7Days: []
    property var hourlyForecast: []
    property int selectedDayIndex: -1
    property string forecastViewMode: "daily" // "daily" | "hourly"
    property int selectedHourIndex: -1
    property bool isRefreshing: false
    property bool isEditingLocation: false
    // Keep alias for template consistency with locationEditorCard
    property alias editingLocation: root.isEditingLocation

    readonly property var previewDayObj: (root.selectedDayIndex >= 0 && root.selectedDayIndex < root.forecast7Days.length) ? root.forecast7Days[root.selectedDayIndex] : null

    readonly property string displayCurrentTemp: {
        if (root.previewDayObj) {
            return (root.useFahrenheit ? root.previewDayObj.temp_max_F : root.previewDayObj.temp_max_C) + "°"
        }
        return root.useFahrenheit ? (root.currentTempF + "°") : (root.currentTempC + "°")
    }
    readonly property string displayFeelsLike: root.useFahrenheit ? (root.feelsLikeF + "°") : (root.feelsLikeC + "°")
    readonly property string activeConditionText: root.previewDayObj ? root.previewDayObj.condition : root.conditionText
    readonly property string activeWeatherCategory: root.previewDayObj ? root.previewDayObj.weather_category : root.weatherCategory
    readonly property string activeWeatherCode: root.previewDayObj ? root.previewDayObj.weather_code : root.weatherCode
    readonly property bool activeIsDay: root.previewDayObj ? (root.selectedDayIndex === 0 ? root.isDay : true) : root.isDay

    readonly property color atmosphereColor: {
        var cat = (root.activeWeatherCategory || "").toLowerCase()
        if (cat.indexOf("thunder") !== -1 || cat.indexOf("storm") !== -1) return "#f59e0b"
        if (cat.indexOf("rain") !== -1 || cat.indexOf("drizzle") !== -1) return "#38bdf8"
        if (cat.indexOf("snow") !== -1 || cat.indexOf("ice") !== -1) return "#bae6fd"
        if (cat.indexOf("cloud") !== -1 || cat.indexOf("fog") !== -1 || cat.indexOf("mist") !== -1 || cat.indexOf("haze") !== -1) {
            return Theme.mix(Theme.accent, "#94a3b8", 0.5)
        }
        return root.activeIsDay ? Theme.accent : "#818cf8"
    }

    readonly property var weekTempBounds: {
        var lo = 999
        var hi = -999
        var arr = root.forecast7Days || []
        for (var i = 0; i < arr.length; i++) {
            var item = arr[i]
            if (!item) continue
            var mn = Number(root.useFahrenheit ? item.temp_min_F : item.temp_min_C)
            var mx = Number(root.useFahrenheit ? item.temp_max_F : item.temp_max_C)
            if (!isNaN(mn) && mn < lo) lo = mn
            if (!isNaN(mx) && mx > hi) hi = mx
        }
        if (lo > hi) return { min: 0, max: 30 }
        return { min: lo, max: Math.max(lo + 1, hi) }
    }

    function applyWeatherData(data) {
        if (!data) return
        var locStr = data.location ? String(data.location).trim() : ""
        var cityStr = data.city ? String(data.city).trim() : ""
        var countryStr = data.country ? String(data.country).trim() : ""
        if (locStr && locStr.toLowerCase() !== "offline") {
            root.location = locStr
        } else if (cityStr && cityStr.toLowerCase() !== "offline") {
            root.location = cityStr + (countryStr ? (", " + countryStr) : "")
        } else if (root.location === "Loading..." || root.location.toLowerCase() === "offline") {
            root.location = "Set Location"
        }
        if (data.offline === false) {
            root._offlineRetries = 0
        }
        if (data.temp_C !== undefined) root.currentTempC = String(data.temp_C)
        if (data.temp_F !== undefined) root.currentTempF = String(data.temp_F)
        if (data.feels_like_C !== undefined) root.feelsLikeC = String(data.feels_like_C)
        if (data.feels_like_F !== undefined) root.feelsLikeF = String(data.feels_like_F)
        if (data.condition) root.conditionText = String(data.condition).trim()
        if (data.weather_category) root.weatherCategory = String(data.weather_category)
        if (data.weather_code) root.weatherCode = String(data.weather_code)
        if (data.is_day !== undefined) root.isDay = Boolean(data.is_day)
        if (data.humidity !== undefined) root.humidity = String(data.humidity)
        if (data.wind_speed !== undefined) root.windSpeed = String(data.wind_speed)
        if (data.wind_dir) root.windDir = String(data.wind_dir)
        if (data.pressure !== undefined) root.pressure = String(data.pressure)
        if (data.uv_index !== undefined) root.uvIndex = String(data.uv_index)
        if (data.sunrise) root.sunrise = String(data.sunrise)
        if (data.sunset) root.sunset = String(data.sunset)
        if (data.forecast_7days && Array.isArray(data.forecast_7days) && data.forecast_7days.length > 0) {
            root.forecast7Days = data.forecast_7days
        }
        if (data.hourly && Array.isArray(data.hourly)) {
            root.hourlyForecast = data.hourly
        }
        hourlyCanvas.requestPaint()
    }

    // Immediate Cache Loader (0ms instant display)
    Process {
        id: cacheLoader
        command: [
            "python3", "-c",
            "import json, os\n" +
            "data = {}\n" +
            "for p in ('~/.local/share/hyprconf/.cache/weather.json', '~/.hyprconf/hypr/.cache/weather_cache.json'):\n" +
            "    fp = os.path.expanduser(p)\n" +
            "    if os.path.exists(fp):\n" +
            "        try:\n" +
            "            d = json.load(open(fp, encoding='utf-8'))\n" +
            "            if d.get('city'):\n" +
            "                data = d\n" +
            "                break\n" +
            "        except Exception: pass\n" +
            "if not data.get('city'):\n" +
            "    lp = os.path.expanduser('~/.local/share/hyprconf/weather_location.json')\n" +
            "    if os.path.exists(lp):\n" +
            "        try: data.update(json.load(open(lp, encoding='utf-8')))\n" +
            "        except Exception: pass\n" +
            "print(json.dumps(data))"
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                if (!text || text.trim().length === 0) return
                try {
                    var parsed = JSON.parse(text.trim())
                    root.applyWeatherData(parsed)
                    root.weatherUpdated()
                } catch(e) {}
            }
        }
    }

    property int _offlineRetries: 0
    Timer {
        id: offlineRetryTimer
        interval: 4500
        repeat: false
        onTriggered: {
            if (!liveFetcher.running) root.refreshWeather()
        }
    }

    // Live Fetcher / Location Saver Process
    Process {
        id: liveFetcher
        command: ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/weather.py", "--force", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.isRefreshing = false
                if (!text || text.trim().length === 0) return
                try {
                    var parsed = JSON.parse(text.trim())
                    root.applyWeatherData(parsed)
                    if (parsed.offline === true && parsed.configured && root._offlineRetries < 8) {
                        root._offlineRetries += 1
                        offlineRetryTimer.restart()
                    }
                    root.weatherUpdated()
                } catch(e) {}
            }
        }
        onExited: {
            root.isRefreshing = false
        }
    }

    function refreshWeather() {
        if (liveFetcher.running) return
        root.isRefreshing = true
        liveFetcher.command = ["python3", root.homeDir + "/.hyprconf/hypr/scripts/py/weather.py", "--force", "--json"]
        liveFetcher.running = true
    }

    function saveLocation(rawText) {
        var raw = (rawText || "").trim()
        if (raw.length === 0) return
        var parts = raw.split(",")
        var city = parts[0].trim()
        var country = parts.length > 1 ? parts.slice(1).join(",").trim() : ""
        if (city.length === 0 && country.length === 0) return

        if (liveFetcher.running) liveFetcher.running = false
        root.isRefreshing = true
        root.editingLocation = false
        liveFetcher.command = [
            "python3",
            root.homeDir + "/.hyprconf/hypr/scripts/py/weather.py",
            "--set-location", city, country,
            "--json"
        ]
        liveFetcher.running = true
    }

    Timer {
        interval: 600000 // 10 minutes auto-refresh
        running: root.active
        repeat: true
        onTriggered: root.refreshWeather()
    }

    onUseFahrenheitChanged: hourlyCanvas.requestPaint()

    onActiveChanged: {
        if (active) {
            if (!root.popupMode) {
                cascadeEnterAnim.start()
            }
            if (!cacheLoader.running) {
                cacheLoader.running = true
            }
            if (root.forecast7Days.length < 7 || root.hourlyForecast.length === 0) {
                root.refreshWeather()
            }
            hourlyCanvas.requestPaint()
        } else {
            root.editingLocation = false
            root.selectedDayIndex = -1
            root.selectedHourIndex = -1
            cascadeEnterAnim.stop()
        }
    }

    ParallelAnimation {
        id: cascadeEnterAnim
        SequentialAnimation {
            PauseAnimation { duration: 0 }
            ParallelAnimation {
                NumberAnimation { target: headerRow; property: "opacity"; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: headerTranslate; property: "y"; to: 0; duration: 220; easing.type: Easing.OutCubic }
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 60 }
            ParallelAnimation {
                NumberAnimation { target: heroCard; property: "opacity"; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
                NumberAnimation { target: heroTranslate; property: "y"; to: 0; duration: 240; easing.type: Easing.OutCubic }
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 120 }
            ParallelAnimation {
                NumberAnimation { target: forecastCard; property: "opacity"; to: 1.0; duration: 220; easing.type: Easing.OutCubic }
                NumberAnimation { target: forecastTranslate; property: "y"; to: 0; duration: 240; easing.type: Easing.OutCubic }
            }
        }
        SequentialAnimation {
            PauseAnimation { duration: 180 }
            NumberAnimation { target: paginationRow; property: "opacity"; to: 1.0; duration: 180; easing.type: Easing.OutCubic }
        }
    }

    // ── MAIN COLUMN LAYOUT ───────────────────────────────────────────────────
    Column {
        anchors.fill: parent
        spacing: 9

        // ── 1. HEADER ROW ────────────────────────────────────────────────────
        Item {
            id: headerRow
            width: parent.width
            height: 36
            opacity: root.popupMode ? 1.0 : 0.0
            transform: Translate { id: headerTranslate; y: root.popupMode ? 0 : -8 }

            // Back / Navigate to Control Center Button
            Rectangle {
                id: backBtn
                visible: !root.popupMode
                width: 30
                height: 30
                radius: 15
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                color: backMouse.containsMouse ? Theme.alpha(Theme.surface, 0.9) : Theme.alpha(Theme.surface, 0.5)
                border.color: backMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                border.width: 1
                scale: backMouse.pressed ? 0.92 : (backMouse.containsMouse ? 1.05 : 1.0)
                Behavior on scale { NumberAnimation { duration: 120 } }
                Behavior on color { ColorAnimation { duration: 120 } }

                Image {
                    anchors.centerIn: parent
                    width: 13
                    height: 13
                    source: root.arrowLeftSvg
                }

                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.backClicked()
                }
            }

            // Title & Location Header Column (No cramped pill, ample readable space)
            Column {
                anchors.left: root.popupMode ? parent.left : backBtn.right
                anchors.leftMargin: root.popupMode ? 2 : 10
                anchors.right: rightControls.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    text: "Weather Forecast"
                    font.family: "Outfit"
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.foreground
                }

                Rectangle {
                    id: locEditPill
                    height: 18
                    width: locRow.implicitWidth + 8
                    radius: 9
                    color: locEditMouse.containsMouse ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        id: locRow
                        anchors.centerIn: parent
                        spacing: 4
                        Image {
                            width: 9
                            height: 9
                            source: root.pinSvg
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: root.location
                            font.family: "Outfit"
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: locEditMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.70)
                            elide: Text.ElideRight
                            width: Math.min(implicitWidth, 195)
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Image {
                            width: 9
                            height: 9
                            source: root.editSvg
                            opacity: locEditMouse.containsMouse ? 0.95 : 0.45
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: locEditMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.editingLocation = !root.editingLocation
                            if (root.editingLocation) {
                                locInput.text = (root.location !== "Loading..." && root.location !== "Offline" && root.location !== "Set Location" && root.location !== "Location Not Set") ? root.location : ""
                                locInput.forceActiveFocus()
                                locInput.selectAll()
                            }
                        }
                    }
                }
            }

            // Right Controls: Unit Toggle (°C/°F) & Refresh Button
            Row {
                id: rightControls
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                // Unit Toggle Capsule
                Rectangle {
                    width: 48
                    height: 24
                    radius: 12
                    color: unitMouse.containsMouse ? Theme.alpha(Theme.surface, 0.9) : Theme.alpha(Theme.surface, 0.5)
                    border.color: Theme.alpha(Theme.foreground, 0.12)
                    border.width: 1
                    anchors.verticalCenter: parent.verticalCenter

                    Row {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                            text: "°C"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: !root.useFahrenheit ? Font.Bold : Font.Normal
                            color: !root.useFahrenheit ? Theme.accent : Theme.alpha(Theme.foreground, 0.45)
                        }
                        Text {
                            text: "/"
                            font.family: "Outfit"
                            font.pixelSize: 9
                            color: Theme.alpha(Theme.foreground, 0.3)
                        }
                        Text {
                            text: "°F"
                            font.family: "Outfit"
                            font.pixelSize: 10
                            font.weight: root.useFahrenheit ? Font.Bold : Font.Normal
                            color: root.useFahrenheit ? Theme.accent : Theme.alpha(Theme.foreground, 0.45)
                        }
                    }

                    MouseArea {
                        id: unitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.useFahrenheit = !root.useFahrenheit
                    }
                }

                // Refresh Button
                Rectangle {
                    id: refreshBtn
                    width: 26
                    height: 26
                    radius: 13
                    color: refreshMouse.containsMouse ? Theme.alpha(Theme.accent, 0.22) : Theme.alpha(Theme.surface, 0.5)
                    border.color: refreshMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.10)
                    border.width: 1
                    scale: refreshMouse.pressed ? 0.90 : (refreshMouse.containsMouse ? 1.06 : 1.0)
                    Behavior on scale { NumberAnimation { duration: 120 } }
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Image {
                        id: refreshImg
                        anchors.centerIn: parent
                        width: 12
                        height: 12
                        source: root.refreshSvg
                        rotation: 0

                        RotationAnimation on rotation {
                            running: root.isRefreshing
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: 700
                        }
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refreshWeather()
                    }
                }
            }
        }

        // ── 2. CURRENT WEATHER HERO CARD (REACTIVE ATMOSPHERE CANVAS) ─────────
        Rectangle {
            id: heroCard
            width: parent.width
            height: 170
            radius: 15
            opacity: root.popupMode ? 1.0 : 0.0
            transform: Translate { id: heroTranslate; y: root.popupMode ? 0 : 14 }
            color: Theme.alpha(Theme.surface, 0.44)
            border.color: Theme.alpha(Theme.foreground, 0.09)
            border.width: root.popupMode ? 0 : 1
            clip: true

            // Atmospheric condition-tinted subtle veil
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: Theme.alpha(root.atmosphereColor, 0.14) }
                    GradientStop { position: 0.58; color: Theme.alpha(root.atmosphereColor, 0.03) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            // Live Procedural Atmospheric Canvas Visualizer (per weather condition)
            WeatherAtmosphere {
                anchors.fill: parent
                active: root.active
                category: root.activeWeatherCategory
                weatherCode: root.activeWeatherCode
                conditionText: root.activeConditionText
                isDay: root.activeIsDay
                mode: "compact"
            }

            GlassRim { horizontalInset: 18; peakOpacity: 0.90 }

            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                // Upper Tier: Temperature + Condition + Futuristic Condition Emblem
                RowLayout {
                    width: parent.width
                    height: 76
                    spacing: 12

                    Text {
                        text: root.displayCurrentTemp
                        font.family: "Outfit"
                        font.pixelSize: 44
                        font.weight: Font.Bold
                        color: Theme.foreground
                        Layout.alignment: Qt.AlignVCenter
                    }

                    // Condition, Feels-like & Daily Extremes / Preview Reset Pill
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: root.activeConditionText
                                font.family: "Outfit"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                                color: Theme.foreground
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }

                            Rectangle {
                                visible: root.previewDayObj !== null
                                Layout.preferredWidth: previewTagTxt.implicitWidth + 14
                                Layout.preferredHeight: 18
                                radius: 9
                                color: Theme.alpha(root.atmosphereColor, 0.20)
                                border.width: 1
                                border.color: Theme.alpha(root.atmosphereColor, 0.55)

                                Text {
                                    id: previewTagTxt
                                    anchors.centerIn: parent
                                    text: root.previewDayObj ? (root.previewDayObj.day + " · Live ✕") : ""
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    color: Theme.foreground
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.selectedDayIndex = -1
                                }
                            }
                        }

                        Rectangle {
                            readonly property var targetItem: root.previewDayObj ? root.previewDayObj : ((root.forecast7Days && root.forecast7Days.length > 0) ? root.forecast7Days[0] : null)
                            readonly property string hi: targetItem ? (root.useFahrenheit ? targetItem.temp_max_F : targetItem.temp_max_C) : "--"
                            readonly property string lo: targetItem ? (root.useFahrenheit ? targetItem.temp_min_F : targetItem.temp_min_C) : "--"
                            implicitWidth: feelsMetaTxt.implicitWidth + 14
                            implicitHeight: 20
                            radius: 6
                            color: Theme.alpha(Theme.background, 0.45)
                            border.width: root.popupMode ? 0 : 1
                            border.color: Theme.alpha(Theme.foreground, 0.07)

                            Text {
                                id: feelsMetaTxt
                                anchors.centerIn: parent
                                text: root.previewDayObj
                                    ? ("L:" + parent.lo + "°  H:" + parent.hi + "°  ·  Rain " + root.previewDayObj.pop + "%  ·  UV " + root.previewDayObj.uv)
                                    : ("Feels " + root.displayFeelsLike + (parent.targetItem ? ("  ·  H:" + parent.hi + "°  L:" + parent.lo + "°") : ""))
                                font.family: "JetBrains Mono"
                                font.pixelSize: 9
                                font.weight: Font.Medium
                                color: Theme.alpha(Theme.foreground, 0.78)
                            }
                        }
                    }

                    // Right Block: Soft Translucent Condition Emblem
                    Rectangle {
                        Layout.preferredWidth: 50
                        Layout.preferredHeight: 50
                        Layout.alignment: Qt.AlignVCenter
                        radius: 25
                        color: Theme.alpha(Theme.background, 0.42)
                        border.color: Theme.alpha(root.atmosphereColor, 0.25)
                        border.width: 1

                        Image {
                            anchors.centerIn: parent
                            width: 26
                            height: 26
                            sourceSize: Qt.size(52, 52)
                            source: root.getConditionIcon(root.activeWeatherCategory, root.activeWeatherCode, root.activeIsDay)
                        }
                    }
                }

                // Lower Tier: Unified Obsidian HUD Telemetry Strip (4 hair-lined cells)
                Rectangle {
                    width: parent.width
                    height: 48
                    radius: 12
                    color: Theme.alpha(Theme.background, 0.46)
                    border.color: Theme.alpha(Theme.foreground, 0.07)
                    border.width: root.popupMode ? 0 : 1

                    Row {
                        anchors.fill: parent

                        // 1. Humidity
                        Item {
                            width: parent.width / 4
                            height: parent.height
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 4
                                    Image { width: 10; height: 10; source: root.dropletSvg; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: "Humidity"; font.family: "Outfit"; font.pixelSize: 9; color: Theme.alpha(Theme.foreground, 0.55); anchors.verticalCenter: parent.verticalCenter }
                                }
                                Text {
                                    text: root.humidity + "%"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: Theme.foreground
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                            Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 24; color: Theme.alpha(Theme.foreground, 0.07) }
                        }

                        // 2. Wind
                        Item {
                            width: parent.width / 4
                            height: parent.height
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 4
                                    Image { width: 10; height: 10; source: root.windSvg; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: "Wind"; font.family: "Outfit"; font.pixelSize: 9; color: Theme.alpha(Theme.foreground, 0.55); anchors.verticalCenter: parent.verticalCenter }
                                }
                                Text {
                                    text: root.windSpeed + " km/h"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: Theme.foreground
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                            Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 24; color: Theme.alpha(Theme.foreground, 0.07) }
                        }

                        // 3. UV Index
                        Item {
                            width: parent.width / 4
                            height: parent.height
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 4
                                    Image { width: 10; height: 10; source: root.uvSvg; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: "UV Index"; font.family: "Outfit"; font.pixelSize: 9; color: Theme.alpha(Theme.foreground, 0.55); anchors.verticalCenter: parent.verticalCenter }
                                }
                                Text {
                                    text: root.uvIndex
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 11
                                    font.weight: Font.Bold
                                    color: Theme.foreground
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                            Rectangle { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 24; color: Theme.alpha(Theme.foreground, 0.07) }
                        }

                        // 4. Pressure
                        Item {
                            width: parent.width / 4
                            height: parent.height
                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 4
                                    Image { width: 10; height: 10; source: root.pressureSvg; anchors.verticalCenter: parent.verticalCenter }
                                    Text { text: "Pressure"; font.family: "Outfit"; font.pixelSize: 9; color: Theme.alpha(Theme.foreground, 0.55); anchors.verticalCenter: parent.verticalCenter }
                                }
                                Text {
                                    text: root.pressure + " hPa"
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: Theme.foreground
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── 3. 7-DAY FORECAST CARD (NEXT 1 WEEK INFO) ────────────────────────
        Rectangle {
            id: forecastCard
            width: parent.width
            height: 234
            radius: 15
            opacity: root.popupMode ? 1.0 : 0.0
            transform: Translate { id: forecastTranslate; y: root.popupMode ? 0 : 18 }
            color: Theme.alpha(Theme.surface, 0.44)
            border.color: Theme.alpha(Theme.foreground, 0.08)
            border.width: root.popupMode ? 0 : 1
            clip: true

            GlassRim { horizontalInset: 18; peakOpacity: 0.70 }

            Column {
                anchors.fill: parent
                anchors.margins: 10
                anchors.topMargin: 8
                spacing: 4

                // Header: Calendar Icon + Mode Title + Segmented Switch (7-Day | Hourly)
                RowLayout {
                    width: parent.width
                    height: 20
                    spacing: 6

                    Image {
                        Layout.preferredWidth: 12
                        Layout.preferredHeight: 12
                        sourceSize: Qt.size(24, 24)
                        source: root.calendarSvg
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: root.forecastViewMode === "hourly" ? "Hourly Outlook (24h)" : "7-Day Forecast"
                        font.family: "Outfit"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                        color: Theme.foreground
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        visible: root.forecastViewMode === "daily"
                        text: root.selectedDayIndex >= 0 ? "· Tap row to reset" : "· Tap day to preview"
                        font.family: "Outfit"
                        font.pixelSize: 9
                        color: Theme.alpha(Theme.foreground, 0.48)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Item { Layout.fillWidth: true }

                    // Segmented HUD Toggle: [ 7-Day | Hourly ]
                    Rectangle {
                        Layout.preferredWidth: 108
                        Layout.preferredHeight: 20
                        radius: 10
                        color: Theme.alpha(Theme.background, 0.55)
                        border.width: root.popupMode ? 0 : 1
                        border.color: Theme.alpha(Theme.foreground, 0.10)

                        Row {
                            anchors.fill: parent
                            anchors.margins: 2
                            spacing: 2

                            Rectangle {
                                width: (parent.width - 2) / 2
                                height: parent.height
                                radius: 8
                                color: root.forecastViewMode === "daily" ? Theme.alpha(Theme.accent, 0.20) : "transparent"
                                border.width: 1
                                border.color: root.forecastViewMode === "daily" ? Theme.accent : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: "7-Day"
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: root.forecastViewMode === "daily" ? Font.Bold : Font.Medium
                                    color: root.forecastViewMode === "daily" ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.forecastViewMode = "daily"
                                }
                            }

                            Rectangle {
                                width: (parent.width - 2) / 2
                                height: parent.height
                                radius: 8
                                color: root.forecastViewMode === "hourly" ? Theme.alpha(Theme.accent, 0.20) : "transparent"
                                border.width: 1
                                border.color: root.forecastViewMode === "hourly" ? Theme.accent : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: "Hourly"
                                    font.family: "Outfit"
                                    font.pixelSize: 9
                                    font.weight: root.forecastViewMode === "hourly" ? Font.Bold : Font.Medium
                                    color: root.forecastViewMode === "hourly" ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.forecastViewMode = "hourly"
                                        hourlyCanvas.requestPaint()
                                    }
                                }
                            }
                        }
                    }
                }

                // 7 Days List
                ListView {
                    id: forecastList
                    visible: root.forecastViewMode === "daily"
                    width: parent.width
                    height: 194
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    interactive: false
                    model: root.forecast7Days

                    delegate: Rectangle {
                        readonly property bool isPreviewed: root.selectedDayIndex === index
                        width: forecastList.width
                        height: 27
                        radius: 7
                        color: isPreviewed
                            ? Theme.alpha(root.atmosphereColor, 0.16)
                            : (rowMouse.containsMouse ? Theme.alpha(Theme.foreground, 0.06) : "transparent")
                        border.width: isPreviewed ? 1 : 0
                        border.color: isPreviewed ? Theme.alpha(root.atmosphereColor, 0.45) : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            spacing: 6

                            // Day Name (e.g. "Today", "Tomorrow", "Thu", ...)
                            Text {
                                width: 56
                                text: modelData.day
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: (index === 0) ? Font.Bold : Font.DemiBold
                                color: (index === 0) ? Theme.accent : Theme.foreground
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            // Weather Vector Icon
                            Image {
                                width: 14
                                height: 14
                                source: root.getConditionIcon(modelData.weather_category, modelData.weather_code, true)
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            // Condition Summary Text
                            Text {
                                width: 100
                                text: modelData.condition
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.Normal
                                color: Theme.alpha(Theme.foreground, 0.85)
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            // Precipitation chance (e.g. 20%)
                            Item {
                                width: 36
                                height: parent.height
                                anchors.verticalCenter: parent.verticalCenter

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    visible: modelData.pop > 0

                                    Image {
                                        width: 8
                                        height: 8
                                        source: root.dropletSvg
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Text {
                                        text: modelData.pop + "%"
                                        font.family: "Outfit"
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        color: "#38bdf8"
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }
                            }

                            // Temperature Range Bar Visualization
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6

                                // Min Temp
                                Text {
                                    width: 24
                                    horizontalAlignment: Text.AlignRight
                                    text: (root.useFahrenheit ? modelData.temp_min_F : modelData.temp_min_C) + "°"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.Normal
                                    color: Theme.alpha(Theme.foreground, 0.55)
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                // Visual Temperature Bar Pill (mapped proportionally across weekly min..max)
                                Rectangle {
                                    width: 46
                                    height: 4
                                    radius: 2
                                    color: Theme.alpha(Theme.foreground, 0.12)
                                    anchors.verticalCenter: parent.verticalCenter
                                    clip: true

                                    readonly property var rawMinVal: root.useFahrenheit ? modelData.temp_min_F : modelData.temp_min_C
                                    readonly property var rawMaxVal: root.useFahrenheit ? modelData.temp_max_F : modelData.temp_max_C
                                    readonly property real dayMin: (rawMinVal !== undefined && rawMinVal !== null && rawMinVal !== "" && !isNaN(Number(rawMinVal))) ? Number(rawMinVal) : root.weekTempBounds.min
                                    readonly property real dayMax: (rawMaxVal !== undefined && rawMaxVal !== null && rawMaxVal !== "" && !isNaN(Number(rawMaxVal))) ? Number(rawMaxVal) : root.weekTempBounds.max
                                    readonly property real weekSpan: Math.max(1, root.weekTempBounds.max - root.weekTempBounds.min)
                                    readonly property real startFrac: Math.max(0.0, Math.min(0.82, (dayMin - root.weekTempBounds.min) / weekSpan))
                                    readonly property real endFrac: Math.max(startFrac + 0.16, Math.min(1.0, (dayMax - root.weekTempBounds.min) / weekSpan))

                                    Rectangle {
                                        x: parent.width * parent.startFrac
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        radius: 2
                                        width: Math.max(7, parent.width * (parent.endFrac - parent.startFrac))
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: "#38bdf8" }
                                            GradientStop { position: 0.55; color: Theme.accent }
                                            GradientStop { position: 1.0; color: "#f59e0b" }
                                        }
                                    }
                                }

                                // Max Temp
                                Text {
                                    width: 24
                                    horizontalAlignment: Text.AlignLeft
                                    text: (root.useFahrenheit ? modelData.temp_max_F : modelData.temp_max_C) + "°"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                    color: Theme.foreground
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedDayIndex = (root.selectedDayIndex === index ? -1 : index)
                        }
                    }
                }

                // Interactive 24h Hourly Temperature Curve + Condition Timeline
                Item {
                    id: hourlyView
                    visible: root.forecastViewMode === "hourly"
                    width: parent.width
                    height: 194

                    readonly property int activeSlotIdx: (root.selectedHourIndex >= 0 && root.selectedHourIndex < root.hourlyForecast.length) ? root.selectedHourIndex : 0
                    readonly property var activeSlot: (root.hourlyForecast && root.hourlyForecast.length > activeSlotIdx) ? root.hourlyForecast[activeSlotIdx] : null

                    // Selected Hour Telemetry Pill
                    Rectangle {
                        id: hourDetailPill
                        anchors.top: parent.top
                        anchors.topMargin: 2
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 28
                        radius: 8
                        color: Theme.alpha(Theme.background, 0.50)
                        border.width: root.popupMode ? 0 : 1
                        border.color: Theme.alpha(Theme.foreground, 0.08)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8

                            Text {
                                text: hourlyView.activeSlot ? hourlyView.activeSlot.label : "Now"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 10
                                font.weight: Font.Bold
                                color: root.atmosphereColor
                            }

                            Text {
                                text: hourlyView.activeSlot ? ((root.useFahrenheit ? hourlyView.activeSlot.temp_F : hourlyView.activeSlot.temp_C) + "°") : "--°"
                                font.family: "JetBrains Mono"
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                color: Theme.foreground
                            }

                            Text {
                                Layout.fillWidth: true
                                text: hourlyView.activeSlot ? hourlyView.activeSlot.condition : "Hover or tap a slot below"
                                font.family: "Outfit"
                                font.pixelSize: 10
                                color: Theme.alpha(Theme.foreground, 0.78)
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: hourlyView.activeSlot && hourlyView.activeSlot.pop > 0
                                text: hourlyView.activeSlot ? ("Rain " + hourlyView.activeSlot.pop + "%") : ""
                                font.family: "JetBrains Mono"
                                font.pixelSize: 9
                                font.weight: Font.Medium
                                color: "#38bdf8"
                            }
                        }
                    }

                    // Smooth Bezier Temperature Curve Canvas
                    Canvas {
                        id: hourlyCanvas
                        anchors.top: hourDetailPill.bottom
                        anchors.topMargin: 6
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 102

                        onPaint: {
                            var ctx = getContext("2d")
                            var w = width
                            var h = height
                            ctx.clearRect(0, 0, w, h)

                            var slots = root.hourlyForecast || []
                            if (slots.length < 2 || w <= 0 || h <= 0) return

                            var temps = []
                            var minT = 999
                            var maxT = -999
                            for (var i = 0; i < slots.length; i++) {
                                var tv = Number(root.useFahrenheit ? slots[i].temp_F : slots[i].temp_C)
                                if (isNaN(tv)) tv = 20
                                temps.push(tv)
                                if (tv < minT) minT = tv
                                if (tv > maxT) maxT = tv
                            }
                            var span = Math.max(2, maxT - minT)
                            var padTop = 20
                            var padBot = 12
                            var usableH = Math.max(12, h - padTop - padBot)
                            var colW = w / slots.length

                            // Horizontal subtle isotherm guide lines
                            ctx.strokeStyle = "rgba(255, 255, 255, 0.06)"
                            ctx.lineWidth = 1
                            for (var g = 0; g < 3; g++) {
                                var gy = padTop + (usableH * (g / 2.0))
                                ctx.beginPath()
                                ctx.moveTo(0, gy)
                                ctx.lineTo(w, gy)
                                ctx.stroke()
                            }

                            var pts = []
                            for (var k = 0; k < temps.length; k++) {
                                var px = (k + 0.5) * colW
                                var norm = (temps[k] - minT) / span
                                var py = padTop + usableH * (1.0 - norm)
                                pts.push({ x: px, y: py, t: temps[k] })
                            }

                            // Area gradient under smooth cubic curve
                            ctx.beginPath()
                            ctx.moveTo(pts[0].x, h)
                            ctx.lineTo(pts[0].x, pts[0].y)
                            for (var j = 1; j < pts.length; j++) {
                                var cx = (pts[j - 1].x + pts[j].x) * 0.5
                                ctx.bezierCurveTo(cx, pts[j - 1].y, cx, pts[j].y, pts[j].x, pts[j].y)
                            }
                            ctx.lineTo(pts[pts.length - 1].x, h)
                            ctx.closePath()

                            var grad = ctx.createLinearGradient(0, padTop, 0, h)
                            grad.addColorStop(0.0, Theme.alpha(root.atmosphereColor, 0.30))
                            grad.addColorStop(1.0, "rgba(0, 0, 0, 0.0)")
                            ctx.fillStyle = grad
                            ctx.fill()

                            // Active vertical hairline
                            var aIdx = hourlyView.activeSlotIdx
                            if (aIdx >= 0 && aIdx < pts.length) {
                                ctx.strokeStyle = Theme.alpha(root.atmosphereColor, 0.35)
                                ctx.lineWidth = 1
                                ctx.beginPath()
                                ctx.moveTo(pts[aIdx].x, padTop - 4)
                                ctx.lineTo(pts[aIdx].x, h)
                                ctx.stroke()
                            }

                            // Stroke curve
                            ctx.beginPath()
                            ctx.moveTo(pts[0].x, pts[0].y)
                            for (var m = 1; m < pts.length; m++) {
                                var cx2 = (pts[m - 1].x + pts[m].x) * 0.5
                                ctx.bezierCurveTo(cx2, pts[m - 1].y, cx2, pts[m].y, pts[m].x, pts[m].y)
                            }
                            ctx.strokeStyle = root.atmosphereColor
                            ctx.lineWidth = 2.0
                            ctx.stroke()

                            // Nodes & Temperature labels
                            ctx.font = "bold 10px 'JetBrains Mono', monospace"
                            ctx.textAlign = "center"
                            for (var n = 0; n < pts.length; n++) {
                                var isAct = (n === aIdx)
                                ctx.beginPath()
                                ctx.arc(pts[n].x, pts[n].y, isAct ? 4.2 : 2.6, 0, Math.PI * 2)
                                ctx.fillStyle = isAct ? "#ffffff" : root.atmosphereColor
                                ctx.fill()

                                if (isAct) {
                                    ctx.beginPath()
                                    ctx.arc(pts[n].x, pts[n].y, 7.5, 0, Math.PI * 2)
                                    ctx.strokeStyle = Theme.alpha(root.atmosphereColor, 0.50)
                                    ctx.lineWidth = 1.5
                                    ctx.stroke()
                                }

                                ctx.fillStyle = isAct ? "#ffffff" : "rgba(255, 255, 255, 0.72)"
                                ctx.fillText(Math.round(pts[n].t) + "°", pts[n].x, pts[n].y - 9)
                            }
                        }
                    }

                    // Bottom Interactive Hourly Slots Strip
                    Row {
                        anchors.top: hourlyCanvas.bottom
                        anchors.topMargin: 4
                        anchors.left: parent.left
                        anchors.right: parent.right
                        height: 50

                        Repeater {
                            model: root.hourlyForecast

                            Rectangle {
                                readonly property bool isSel: hourlyView.activeSlotIdx === index
                                width: root.hourlyForecast.length > 0 ? (parent.width / root.hourlyForecast.length) : 48
                                height: 50
                                radius: 7
                                color: isSel ? Theme.alpha(root.atmosphereColor, 0.14) : "transparent"
                                border.width: 1
                                border.color: isSel ? Theme.alpha(root.atmosphereColor, 0.35) : "transparent"

                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3

                                    Image {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 13
                                        height: 13
                                        sourceSize: Qt.size(26, 26)
                                        source: root.getConditionIcon(modelData.weather_category, modelData.weather_code, modelData.is_day)
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.label
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 8
                                        font.weight: isSel ? Font.Bold : Font.Medium
                                        color: isSel ? Theme.foreground : Theme.alpha(Theme.foreground, 0.58)
                                    }

                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: modelData.pop > 0 ? (modelData.pop + "%") : " "
                                        font.family: "JetBrains Mono"
                                        font.pixelSize: 8
                                        color: "#38bdf8"
                                        opacity: modelData.pop > 0 ? 0.9 : 0.0
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: {
                                        root.selectedHourIndex = index
                                        hourlyCanvas.requestPaint()
                                    }
                                    onClicked: {
                                        root.selectedHourIndex = index
                                        hourlyCanvas.requestPaint()
                                    }
                                }
                            }
                        }
                    }

                    // Empty Hourly State Fallback
                    Text {
                        anchors.centerIn: parent
                        visible: !root.hourlyForecast || root.hourlyForecast.length === 0
                        text: "Refreshing hourly outlook..."
                        font.family: "Outfit"
                        font.pixelSize: 11
                        color: Theme.alpha(Theme.foreground, 0.55)
                    }
                }
            }
        }

        // ── 4. PAGINATION DOTS PILL (3 PAGES: 1=Weather, 2=Control Center, 3=System Info) ────
        Item {
            id: paginationRow
            visible: !root.popupMode
            width: parent.width
            height: root.popupMode ? 0 : 22
            opacity: 0.0

            // Centered 3 Pagination Dots
            Row {
                anchors.centerIn: parent
                spacing: 7

                // Dot 1: Page 1 (Weather) - ACTIVE
                Rectangle {
                    width: 20
                    height: 4
                    radius: 2
                    color: "#38bdf8"
                    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }

                // Dot 2: Page 2 (Control Center) - Clickable
                Rectangle {
                    width: 5
                    height: 4
                    radius: 2
                    color: dot2Mouse.containsMouse ? Theme.foreground : Theme.alpha(Theme.foreground, 0.24)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    MouseArea {
                        id: dot2Mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pageDotClicked(1)
                    }
                }

                // Dot 3: Page 3 (System Info) - Clickable
                Rectangle {
                    width: 5
                    height: 4
                    radius: 2
                    color: dot3Mouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.24)
                    Behavior on color { ColorAnimation { duration: 150 } }

                    MouseArea {
                        id: dot3Mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pageDotClicked(2)
                    }
                }
            }

            // Right: Ghost Next Page Button (Control Center)
            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 22
                width: nextRow.width + 14
                radius: 11
                color: nextMouse.containsMouse ? Theme.alpha(Theme.accent, 0.14) : "transparent"
                border.width: nextMouse.containsMouse ? 1 : 0
                border.color: nextMouse.containsMouse ? Theme.alpha(Theme.accent, 0.40) : "transparent"
                scale: nextMouse.pressed ? 0.94 : 1.0
                Behavior on scale { NumberAnimation { duration: 120 } }
                Behavior on color { ColorAnimation { duration: 120 } }

                Row {
                    id: nextRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "Control Center"
                        font.family: "Outfit"
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        color: nextMouse.containsMouse ? Theme.accent : Theme.alpha(Theme.foreground, 0.65)
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Image {
                        width: 10
                        height: 10
                        source: root.arrowRightSvg
                        opacity: nextMouse.containsMouse ? 1.0 : 0.65
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.navigateToControl()
                }
            }
        }
    }

    // ── INLINE LOCATION EDITOR OVERLAY ────────────────────────────────────────
    Rectangle {
        id: locationEditorCard
        anchors.left: parent.left
        anchors.right: parent.right
        y: 42
        height: 46
        z: 30
        radius: 14
        visible: opacity > 0.01
        opacity: root.editingLocation ? 1.0 : 0.0
        color: Theme.alpha(Theme.surface, 0.96)
        border.width: 1
        border.color: Theme.alpha(Theme.accent, 0.45)

        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 6

            Image {
                width: 12
                height: 12
                source: root.pinSvg
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                Layout.fillWidth: true
                height: 30
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: 9
                    color: Theme.alpha(Theme.background, 0.72)
                    border.width: 1
                    border.color: locInput.activeFocus ? Theme.accent : Theme.alpha(Theme.foreground, 0.14)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: 9
                    anchors.right: parent.right
                    anchors.rightMargin: 9
                    text: "City, Country (e.g. Dhaka, Bangladesh)"
                    font.family: "Outfit"
                    font.pixelSize: 11
                    color: Theme.alpha(Theme.foreground, 0.38)
                    elide: Text.ElideRight
                    visible: locInput.text.length === 0
                }

                TextInput {
                    id: locInput
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: "Outfit"
                    font.pixelSize: 11
                    color: Theme.foreground
                    selectionColor: Theme.alpha(Theme.accent, 0.45)
                    selectedTextColor: Theme.foreground
                    clip: true
                    onAccepted: root.saveLocation(locInput.text)
                    Keys.onEscapePressed: root.editingLocation = false
                }
            }

            Rectangle {
                width: 48
                height: 28
                radius: 9
                Layout.alignment: Qt.AlignVCenter
                color: saveLocMouse.containsMouse ? Theme.alpha(Theme.accent, 0.9) : Theme.accent

                Text {
                    anchors.centerIn: parent
                    text: "Save"
                    font.family: "Outfit"
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: Theme.on_primary
                }

                MouseArea {
                    id: saveLocMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.saveLocation(locInput.text)
                }
            }

            Rectangle {
                width: 26
                height: 28
                radius: 9
                Layout.alignment: Qt.AlignVCenter
                color: cancelLocMouse.containsMouse ? Theme.alpha(Theme.error, 0.22) : Theme.alpha(Theme.background, 0.55)
                border.width: 1
                border.color: cancelLocMouse.containsMouse ? Theme.alpha(Theme.error, 0.55) : Theme.alpha(Theme.foreground, 0.12)

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    font.family: "Outfit"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: Theme.alpha(Theme.foreground, 0.85)
                }

                MouseArea {
                    id: cancelLocMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.editingLocation = false
                }
            }
        }
    }
}
