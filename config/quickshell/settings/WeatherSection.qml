import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "."

Item {
    id: weatherRoot
    anchors.fill: parent

    function svgUrl(svgContent) {
        return "data:image/svg+xml;utf8," + encodeURIComponent(svgContent)
    }

    readonly property string windSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17.7 7.7a2.5 2.5 0 1 1 1.8 4.3H2"/><path d="M9.6 4.6A2 2 0 1 1 11 8H2"/><path d="M12.6 19.4A2 2 0 1 0 14 16H2"/></svg>')
    readonly property string dropSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2.69l5.66 5.66a8 8 0 1 1-11.31 0z"/></svg>')
    readonly property string gaugeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m12 14 4-4"/><path d="M3.34 19a10 10 0 1 1 17.32 0"/></svg>')
    readonly property string sunSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/></svg>')
    readonly property string compassSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polygon points="16.24 7.76 14.12 14.12 7.76 16.24 9.88 9.88 16.24 7.76"/></svg>')
    readonly property string sunriseSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#f59e0b" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v6"/><path d="m4.93 10.93 1.41 1.41"/><path d="M20 18h2"/><path d="m19.07 10.93-1.41 1.41"/><path d="M22 22H2"/><path d="m8 6 4-4 4 4"/><path d="M16 18a4 4 0 0 0-8 0"/></svg>')
    readonly property string sunsetSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#ef4444" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 10V2"/><path d="m4.93 10.93 1.41 1.41"/><path d="M20 18h2"/><path d="m19.07 10.93-1.41 1.41"/><path d="M22 22H2"/><path d="m16 6-4 4-4-4"/><path d="M16 18a4 4 0 0 0-8 0"/></svg>')
    readonly property string eyeSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M2 12s3-7 10-7 10 7 10 7-3 7-10 7-10-7-10-7Z"/><circle cx="12" cy="12" r="3"/></svg>')
    readonly property string zapSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#fbbf24" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>')
    readonly property string snowSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#38bdf8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m10 4 2 2 2-2"/><path d="m10 20 2-2 2 2"/><path d="m4 14 2-2-2-2"/><path d="m20 14-2-2 2-2"/><path d="m7.05 7.05 2.12 2.12"/><path d="m14.83 14.83 2.12 2.12"/><path d="m16.95 7.05-2.12 2.12"/><path d="m9.17 14.83-2.12 2.12"/><path d="M12 2v20"/><path d="M2 12h20"/></svg>')
    readonly property string cloudSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z"/></svg>')
    readonly property string rainSvg: svgUrl('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="' + Theme.accent + '" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 14.899A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 2.5 8.242"/><path d="M16 14v6"/><path d="M8 14v6"/><path d="M12 16v6"/></svg>')

    // ── Live Weather Data Model ──────────────────────────────────────────────
    property var weatherData: ({
        configured: false,
        city: "",
        country: "",
        location: "Location Not Set",
        text: "Please set your location",
        temp_C: "--",
        temp_F: "--",
        feels_like_C: "--",
        condition: "Awaiting location input",
        weather_category: "sunny",
        weather_code: "113",
        humidity: "--",
        wind_speed: "--",
        wind_dir: "--",
        pressure: "--",
        visibility: "--",
        uv_index: "--",
        sunrise: "06:00 AM",
        sunset: "06:00 PM",
        moon_phase: "New Moon",
        day_progress: 0.5,
        is_day: true
    })

    property bool isFetching: false
    property bool pendingSaveToast: false
    property string simulatedCategoryOverride: Quickshell.env("QS_WEATHER_SIM") || ""
    property string activeAnimCategory: {
        if (simulatedCategoryOverride.length > 0) return simulatedCategoryOverride
        return (weatherData && weatherData.weather_category) ? weatherData.weather_category : "sunny"
    }

    // Process to query weather.py
    property int _offlineRetries: 0
    Timer {
        id: weatherRetryTimer
        interval: 4500
        repeat: false
        onTriggered: {
            if (weatherRoot.visible && !weatherProc.running) weatherRoot.refreshWeather(false)
        }
    }

    Process {
        id: weatherProc
        command: ["python3", window.homeDir + "/.hyprconf/hypr/scripts/py/weather.py", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        var parsed = JSON.parse(text.trim())
                        weatherRoot.weatherData = parsed
                        if (parsed.city !== undefined && parsed.city.length > 0 && parsed.city.toLowerCase() !== "offline") {
                            window.liveWeatherCity = parsed.city
                            if (window.lockscreenLoaded && window.config && window.config.modules) window.config.modules.weather_city = parsed.city
                            if (!cityInput.activeFocus) cityInput.text = parsed.city
                        }
                        if (parsed.country !== undefined && parsed.country.length > 0 && parsed.country.toLowerCase() !== "offline") {
                            window.liveWeatherCountry = parsed.country
                            if (window.lockscreenLoaded && window.config && window.config.modules) window.config.modules.weather_country = parsed.country
                            if (!countryInput.activeFocus) countryInput.text = parsed.country
                        }
                        if (parsed.offline === true && parsed.configured && weatherRoot._offlineRetries < 6) {
                            weatherRoot._offlineRetries += 1
                            weatherRetryTimer.restart()
                        } else if (!parsed.offline) {
                            weatherRoot._offlineRetries = 0
                        }
                        if (weatherRoot.pendingSaveToast) {
                            weatherRoot.pendingSaveToast = false
                            window.toastMessage = "Weather location saved: " + (parsed.location || parsed.city || "Updated")
                            window.showSaveToast = true
                            toastTimer.restart()
                        }
                    } catch(e) {
                        console.log("[WeatherSection] Parse error:", e)
                    }
                }
                weatherRoot.pendingSaveToast = false
            }
        }
        onRunningChanged: {
            if (!running) {
                weatherRoot.isFetching = false
            }
        }
    }

    Component.onCompleted: {
        weatherRoot.refreshWeather(false)
    }

    function refreshWeather(force) {
        var c = cityInput.text.trim()
        var co = countryInput.text.trim()
        if (force && (c.length > 0 || co.length > 0)) {
            weatherRoot.applyLocation(c, co)
            return
        }

        if (weatherProc.running) weatherProc.running = false
        weatherRoot.pendingSaveToast = false
        weatherRoot.isFetching = true
        var args = ["python3", window.homeDir + "/.hyprconf/hypr/scripts/py/weather.py", "--json"]
        if (force) args.push("--force")
        if (c.length > 0) args.push("--city", c)
        if (co.length > 0) args.push("--country", co)
        weatherProc.command = args
        weatherProc.running = true
    }

    function applyLocation(c, co) {
        c = (c || "").trim()
        co = (co || "").trim()
        if (c.length === 0 && co.length === 0) return

        cityInput.text = c
        countryInput.text = co
        window.liveWeatherCity = c
        window.liveWeatherCountry = co
        if (!window.config.modules) window.config.modules = {}
        window.config.modules.weather_city = c
        window.config.modules.weather_country = co

        if (weatherProc.running) weatherProc.running = false
        weatherRoot.pendingSaveToast = true
        weatherRoot.isFetching = true
        weatherProc.command = [
            "python3",
            window.homeDir + "/.hyprconf/hypr/scripts/py/weather.py",
            "--set-location", c, co,
            "--json"
        ]
        weatherProc.running = true
    }

    // ═════════════════════════════════════════════════════════════════════════
    // ── FUTURISTIC PROCEDURAL ATMOSPHERE ENGINE (CANVAS BACKDROP + WINDOW GLASS)
    // ═════════════════════════════════════════════════════════════════════════
    Item {
        id: windowGlassViewport
        anchors.fill: parent
        clip: true

        // Ambient Sky Gradient Backdrop
        Rectangle {
            id: outdoorSky
            anchors.fill: parent

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: {
                        var cat = weatherRoot.activeAnimCategory
                        if (cat === "rain" || cat === "thunder") return "#060b14"
                        if (cat === "snow") return "#091322"
                        if (cat === "sunny" || cat === "clear") {
                            return (weatherRoot.weatherData && !weatherRoot.weatherData.is_day) ? "#050811" : "#0b1a2e"
                        }
                        if (cat === "cloudy") return "#0a1019"
                        if (cat === "fog") return "#0d131d"
                        return Theme.background
                    }
                    Behavior on color { ColorAnimation { duration: 700 } }
                }
                GradientStop {
                    position: 0.60
                    color: {
                        var cat = weatherRoot.activeAnimCategory
                        if (cat === "rain" || cat === "thunder") return "#0b1422"
                        if (cat === "snow") return "#101e30"
                        if (cat === "sunny" || cat === "clear") {
                            return (weatherRoot.weatherData && !weatherRoot.weatherData.is_day) ? "#0a101d" : "#12263f"
                        }
                        if (cat === "cloudy") return "#101722"
                        if (cat === "fog") return "#131b26"
                        return Theme.background
                    }
                    Behavior on color { ColorAnimation { duration: 700 } }
                }
                GradientStop {
                    position: 1.0
                    color: Theme.alpha(Theme.background, 0.96)
                }
            }
        }

        // Smooth Procedural Canvas Weather Renderer (Solar Reticle / Aurora / Cloud Ribbons / Storm Lightning / Hex Snow / Fog Waves)
        WeatherAtmosphere {
            anchors.fill: parent
            active: weatherRoot.visible && (typeof window === "undefined" || !window || window.activeRootNav === 3)
            category: weatherRoot.activeAnimCategory
            weatherCode: (weatherRoot.weatherData && weatherRoot.weatherData.weather_code) ? String(weatherRoot.weatherData.weather_code) : "0"
            conditionText: (weatherRoot.weatherData && weatherRoot.weatherData.condition) ? String(weatherRoot.weatherData.condition) : ""
            isDay: weatherRoot.simulatedCategoryOverride === "sunny"
                ? true
                : ((weatherRoot.weatherData && weatherRoot.weatherData.is_day !== undefined) ? weatherRoot.weatherData.is_day : true)
            mode: "backdrop"
        }

        // Subtle Architectural Window Glass Reflection Sheen
        Rectangle {
            anchors.centerIn: parent
            width: parent.width * 1.4
            height: 110
            rotation: -26
            opacity: (weatherRoot.activeAnimCategory === "sunny") ? 0.05 : 0.025
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: "#ffffff" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // ── MAIN CONTENT SCROLL AREA (FLICKABLE + VERTICAL SCROLLBAR) ────────────
    // ═════════════════════════════════════════════════════════════════════════
    Flickable {
        id: flickableArea
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentCol.implicitHeight + 80
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar {
            anchors.right: parent.right
            anchors.rightMargin: 4
            policy: ScrollBar.AsNeeded
        }

        WheelHandler {
            onWheel: function(event) {
                flickableArea.contentY = Math.max(0, Math.min(flickableArea.contentHeight - flickableArea.height, flickableArea.contentY - event.angleDelta.y))
            }
        }

        Column {
            id: contentCol
            width: Math.min(parent.width - 48, 920)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 20
            spacing: 16

            // ─────────────────────────────────────────────────────────────────
            // CARD 1: LOCATION SETUP, TELEMETRY FETCH & SIMULATION CONTROLS
            // ─────────────────────────────────────────────────────────────────
            Rectangle {
                width: parent.width
                implicitHeight: card1Col.implicitHeight + 36
                height: implicitHeight
                radius: 14
                color: Theme.alpha(Theme.surface, 0.46)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)

                Column {
                    id: card1Col
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 18
                    spacing: 14

                    // Header Row: Title, Subtitle, and Fetch Button
                    Row {
                        width: parent.width
                        spacing: 12

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24
                            height: 24
                            source: weatherRoot.sunSvg
                            sourceSize: Qt.size(48, 48)
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 24 - 12 - 150 - 12
                            spacing: 2

                            Text {
                                text: "Weather & Atmospheric Telemetry"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 16
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: "View live weather streaming through architectural window glass with realistic physics"
                                color: Theme.alpha(Theme.foreground, 0.60)
                                font.family: "Outfit"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }

                        // Fetch / Refresh Button
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 136
                            height: 32
                            radius: 9
                            color: fetchMouse.containsMouse ? Theme.alpha(Theme.accent, 0.24) : Theme.alpha(Theme.accent, 0.14)
                            border.width: 1
                            border.color: Theme.accent
                            opacity: weatherRoot.isFetching ? 0.75 : 1.0
                            Behavior on color { ColorAnimation { duration: 150 } }

                            Row {
                                anchors.centerIn: parent
                                spacing: 7

                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 13
                                    height: 13
                                    source: window.refreshSvg
                                    sourceSize: Qt.size(26, 26)

                                    NumberAnimation on rotation {
                                        running: weatherRoot.isFetching
                                        from: 0; to: 360
                                        duration: 900
                                        loops: Animation.Infinite
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: weatherRoot.isFetching ? "Saving..." : "Apply & Fetch"
                                    color: Theme.accent
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }

                            MouseArea {
                                id: fetchMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: weatherRoot.refreshWeather(true)
                            }
                        }
                    }

                    // Divider Line
                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.alpha(Theme.foreground, 0.08)
                    }

                    // Location Input Fields (Two Columns Side-by-Side)
                    Row {
                        width: parent.width
                        spacing: 14

                        // City Input Box
                        Column {
                            width: (parent.width - 14) / 2
                            spacing: 4

                            Text {
                                text: "City / Town:"
                                color: Theme.alpha(Theme.foreground, 0.85)
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            Rectangle {
                                width: parent.width
                                height: 38
                                radius: 10
                                color: Theme.alpha(Theme.background, 0.65)
                                border.width: 1
                                border.color: cityInput.activeFocus ? Theme.accent : Theme.alpha(Theme.accent, 0.28)

                                Item {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 8

                                    TextField {
                                        id: cityInput
                                        anchors.fill: parent
                                        rightPadding: 28
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        text: window.liveWeatherCity
                                        placeholderText: "Enter City (e.g. London, Tokyo)..."
                                        placeholderTextColor: Theme.alpha(Theme.foreground, 0.38)
                                        background: null
                                        selectByMouse: true
                                        onAccepted: weatherRoot.applyLocation(cityInput.text.trim(), countryInput.text.trim())
                                    }

                                    Rectangle {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 20
                                        height: 20
                                        radius: 10
                                        color: Theme.alpha(Theme.surface, 0.60)
                                        visible: cityInput.text.length > 0

                                        Image {
                                            anchors.centerIn: parent
                                            width: 8; height: 8
                                            source: window.closeSvg
                                            sourceSize: Qt.size(16, 16)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: cityInput.text = ""
                                        }
                                    }
                                }
                            }
                        }

                        // Country Input Box
                        Column {
                            width: (parent.width - 14) / 2
                            spacing: 4

                            Text {
                                text: "Country:"
                                color: Theme.alpha(Theme.foreground, 0.85)
                                font.family: "Outfit"
                                font.pixelSize: 11
                                font.weight: Font.Medium
                            }

                            Rectangle {
                                width: parent.width
                                height: 38
                                radius: 10
                                color: Theme.alpha(Theme.background, 0.65)
                                border.width: 1
                                border.color: countryInput.activeFocus ? Theme.accent : Theme.alpha(Theme.accent, 0.28)

                                Item {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 8

                                    TextField {
                                        id: countryInput
                                        anchors.fill: parent
                                        rightPadding: 28
                                        verticalAlignment: TextInput.AlignVCenter
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 12
                                        text: window.liveWeatherCountry
                                        placeholderText: "Enter Country (e.g. United Kingdom, Japan)..."
                                        placeholderTextColor: Theme.alpha(Theme.foreground, 0.38)
                                        background: null
                                        selectByMouse: true
                                        onAccepted: weatherRoot.applyLocation(cityInput.text.trim(), countryInput.text.trim())
                                    }

                                    Rectangle {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 20
                                        height: 20
                                        radius: 10
                                        color: Theme.alpha(Theme.surface, 0.60)
                                        visible: countryInput.text.length > 0

                                        Image {
                                            anchors.centerIn: parent
                                            width: 8; height: 8
                                            source: window.closeSvg
                                            sourceSize: Qt.size(16, 16)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: countryInput.text = ""
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Row 1: Quick City Presets
                    Row {
                        spacing: 8
                        width: parent.width

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Quick Cities:"
                            color: Theme.alpha(Theme.foreground, 0.55)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }

                        Repeater {
                            model: [
                                { label: "London", city: "London", country: "United Kingdom" },
                                { label: "Tokyo", city: "Tokyo", country: "Japan" },
                                { label: "New York", city: "New York", country: "USA" },
                                { label: "Paris", city: "Paris", country: "France" },
                                { label: "Oslo", city: "Oslo", country: "Norway" }
                            ]

                            Rectangle {
                                height: 24
                                width: cityPillTxt.implicitWidth + 16
                                radius: 8
                                readonly property bool isSelected: cityInput.text === modelData.city
                                color: isSelected ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                                border.width: 1
                                border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                                Text {
                                    id: cityPillTxt
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: parent.isSelected ? Theme.accent : Theme.foreground
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: parent.isSelected ? Font.DemiBold : Font.Normal
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        weatherRoot.simulatedCategoryOverride = ""
                                        weatherRoot.applyLocation(modelData.city, modelData.country)
                                    }
                                }
                            }
                        }
                    }

                    // Row 2: Atmospheric Condition Simulator & Effects Test
                    Row {
                        spacing: 8
                        width: parent.width

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Window Glass View:"
                            color: Theme.alpha(Theme.foreground, 0.55)
                            font.family: "Outfit"
                            font.pixelSize: 11
                        }

                        Repeater {
                            model: [
                                { label: "Auto (Live)", cat: "" },
                                { label: "Clear Sun", cat: "sunny" },
                                { label: "Rain on Glass", cat: "rain" },
                                { label: "Thunderstorm", cat: "thunder" },
                                { label: "Snow & Frost", cat: "snow" },
                                { label: "Dark Clouds", cat: "cloudy" },
                                { label: "Glass Fog", cat: "fog" }
                            ]

                            Rectangle {
                                height: 24
                                width: simPillTxt.implicitWidth + 16
                                radius: 8
                                readonly property bool isSelected: {
                                    if (modelData.cat === "") return weatherRoot.simulatedCategoryOverride === ""
                                    return weatherRoot.activeAnimCategory === modelData.cat
                                }
                                color: isSelected ? Theme.alpha(Theme.accent, 0.16) : Theme.alpha(Theme.background, 0.45)
                                border.width: 1
                                border.color: isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.08)

                                Text {
                                    id: simPillTxt
                                    anchors.centerIn: parent
                                    text: modelData.label
                                    color: parent.isSelected ? Theme.accent : Theme.alpha(Theme.foreground, 0.80)
                                    font.family: "Outfit"
                                    font.pixelSize: 10
                                    font.weight: parent.isSelected ? Font.DemiBold : Font.Normal
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        weatherRoot.simulatedCategoryOverride = modelData.cat
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ─────────────────────────────────────────────────────────────────
            // CARD 2: HERO LIVE WEATHER OVERVIEW (APPLE WEATHER OBSIDIAN STYLE)
            // ─────────────────────────────────────────────────────────────────
            Rectangle {
                width: parent.width
                implicitHeight: card2Col.implicitHeight + 36
                height: implicitHeight
                radius: 14
                color: Theme.alpha(Theme.surface, 0.46)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)

                Column {
                    id: card2Col
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 18
                    spacing: 10

                    // Top Row: Big Temperature, Condition Badges & Live Status Pill
                    Row {
                        width: parent.width

                        // Left: Temperature and Badges
                        Column {
                            width: parent.width - 240
                            spacing: 6

                            Row {
                                spacing: 14

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (weatherRoot.weatherData && weatherRoot.weatherData.temp_C !== "--")
                                        ? (weatherRoot.weatherData.temp_C + "°C")
                                        : "--°C"
                                    color: Theme.foreground
                                    font.family: "Outfit"
                                    font.pixelSize: 48
                                    font.weight: Font.Light
                                }

                                // Condition Badge
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 28
                                    radius: 14
                                    width: condBadgeRow.implicitWidth + 20
                                    color: Theme.alpha(Theme.accent, 0.20)
                                    border.width: 1
                                    border.color: Theme.accent

                                    Row {
                                        id: condBadgeRow
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 14; height: 14
                                            source: {
                                                var c = weatherRoot.activeAnimCategory
                                                if (c === "rain") return weatherRoot.rainSvg
                                                if (c === "thunder") return weatherRoot.zapSvg
                                                if (c === "snow") return weatherRoot.snowSvg
                                                if (c === "cloudy" || c === "fog") return weatherRoot.cloudSvg
                                                return weatherRoot.sunSvg
                                            }
                                            sourceSize: Qt.size(28, 28)
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: {
                                                if (weatherRoot.simulatedCategoryOverride.length > 0) {
                                                    return weatherRoot.simulatedCategoryOverride.toUpperCase() + " (WINDOW VIEW)"
                                                }
                                                return (weatherRoot.weatherData && weatherRoot.weatherData.condition) ? weatherRoot.weatherData.condition : "Awaiting Location"
                                            }
                                            color: Theme.accent
                                            font.family: "Outfit"
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                }

                                // Day/Night Celestial Badge
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 26
                                    radius: 13
                                    width: dayNightRow.implicitWidth + 16
                                    color: Theme.alpha(Theme.surface, 0.60)
                                    border.width: 1
                                    border.color: Theme.alpha(Theme.foreground, 0.15)

                                    Row {
                                        id: dayNightRow
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Image {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 12; height: 12
                                            source: (weatherRoot.weatherData && !weatherRoot.weatherData.is_day) ? weatherRoot.sunsetSvg : weatherRoot.sunSvg
                                            sourceSize: Qt.size(24, 24)
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: (weatherRoot.weatherData && !weatherRoot.weatherData.is_day) ? "Nighttime" : "Daytime"
                                            color: Theme.alpha(Theme.foreground, 0.75)
                                            font.family: "Outfit"
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                        }
                                    }
                                }
                            }

                            // Location Name
                            Text {
                                text: (weatherRoot.weatherData && weatherRoot.weatherData.location && weatherRoot.weatherData.location.length > 0 && weatherRoot.weatherData.configured && weatherRoot.weatherData.location.toLowerCase() !== "offline")
                                    ? weatherRoot.weatherData.location
                                    : (cityInput.text.length > 0 ? (cityInput.text + (countryInput.text.length > 0 ? (", " + countryInput.text) : "")) : "Location Not Configured")
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                            }

                            // Feels Like & Meteorological Summary
                            Text {
                                text: (weatherRoot.weatherData && weatherRoot.weatherData.feels_like_C !== "--")
                                    ? ("Feels like " + weatherRoot.weatherData.feels_like_C + "°C  •  Humidity: " + weatherRoot.weatherData.humidity + "%  •  Wind: " + weatherRoot.weatherData.wind_speed + " km/h " + weatherRoot.weatherData.wind_dir)
                                    : "Enter your City & Country above or select a preset to stream live weather data"
                                color: Theme.alpha(Theme.foreground, 0.65)
                                font.family: "Outfit"
                                font.pixelSize: 12
                            }
                        }

                        // Right: Live Atmospheric Simulation Indicator Badge
                        Column {
                            width: 240
                            spacing: 6

                            Rectangle {
                                anchors.right: parent.right
                                height: 32
                                radius: 16
                                width: animBadgeRow.implicitWidth + 24
                                color: Theme.alpha(Theme.accent, 0.18)
                                border.width: 1
                                border.color: Theme.alpha(Theme.accent, 0.45)

                                Row {
                                    id: animBadgeRow
                                    anchors.centerIn: parent
                                    spacing: 8

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 8; height: 8; radius: 4
                                        color: "#22c55e"

                                        SequentialAnimation on opacity {
                                            loops: Animation.Infinite
                                            running: true
                                            NumberAnimation { from: 0.4; to: 1.0; duration: 1100; easing.type: Easing.InOutSine }
                                            NumberAnimation { from: 1.0; to: 0.4; duration: 1100; easing.type: Easing.InOutSine }
                                        }
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: (weatherRoot.simulatedCategoryOverride.length > 0)
                                            ? ("WINDOW: " + weatherRoot.activeAnimCategory.toUpperCase())
                                            : ("LIVE WINDOW: " + weatherRoot.activeAnimCategory.toUpperCase())
                                        color: Theme.foreground
                                        font.family: "Outfit"
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }

                            Text {
                                anchors.right: parent.right
                                text: "Architectural Window Glass Physics"
                                color: Theme.alpha(Theme.foreground, 0.45)
                                font.family: "Outfit"
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }

            // ─────────────────────────────────────────────────────────────────
            // CARD 3: CELESTIAL SOLAR TRAJECTORY & HORIZON ARC
            // ─────────────────────────────────────────────────────────────────
            Rectangle {
                width: parent.width
                implicitHeight: 200
                height: implicitHeight
                radius: 14
                color: Theme.alpha(Theme.surface, 0.46)
                border.width: 1
                border.color: Theme.alpha(Theme.foreground, 0.08)
                clip: true

                Column {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 10

                    // Card Title Row
                    Row {
                        width: parent.width

                        Column {
                            width: parent.width - 200
                            spacing: 2
                            Text {
                                text: "Solar Trajectory & Celestial Horizon"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Calculated from local astronomical coordinates"
                                color: Theme.alpha(Theme.foreground, 0.50)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                        }

                        // Day progression status badge
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            height: 24
                            radius: 12
                            width: dayProgText.implicitWidth + 18
                            color: Theme.alpha(Theme.surface, 0.60)
                            border.width: 1
                            border.color: Theme.alpha(Theme.foreground, 0.15)

                            Text {
                                id: dayProgText
                                anchors.centerIn: parent
                                text: {
                                    var p = weatherRoot.weatherData ? weatherRoot.weatherData.day_progress : 0.5
                                    var pct = Math.round(p * 100)
                                    return (weatherRoot.weatherData && !weatherRoot.weatherData.is_day) ? "Nighttime Orbit" : ("Daylight Progress: " + pct + "%")
                                }
                                color: Theme.alpha(Theme.foreground, 0.75)
                                font.family: "Outfit"
                                font.pixelSize: 10
                                font.weight: Font.Medium
                            }
                        }
                    }

                    // Arc Canvas Area
                    Item {
                        id: arcContainer
                        width: parent.width
                        height: 115

                        readonly property real leftX: 50
                        readonly property real rightX: arcContainer.width - 50
                        readonly property real arcW: rightX - leftX
                        readonly property real baseY: arcContainer.height - 28
                        readonly property real peakH: 60

                        readonly property real progress: {
                            var p = weatherRoot.weatherData ? weatherRoot.weatherData.day_progress : 0.5
                            return Math.max(0.0, Math.min(1.0, p))
                        }

                        readonly property real sunX: leftX + progress * arcW
                        readonly property real sunY: baseY - 4 * peakH * progress * (1.0 - progress)

                        // Canvas drawing parabolic daylight arc and horizon
                        Canvas {
                            id: arcCanvas
                            anchors.fill: parent
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()

                                var lx = arcContainer.leftX
                                var rx = arcContainer.rightX
                                var by = arcContainer.baseY
                                var h = arcContainer.peakH

                                // Ground Horizon Baseline
                                ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.12)
                                ctx.lineWidth = 1.5
                                ctx.beginPath()
                                ctx.moveTo(lx - 25, by)
                                ctx.lineTo(rx + 25, by)
                                ctx.stroke()

                                // Parabolic Daylight Arc Track
                                ctx.strokeStyle = Theme.alpha(Theme.accent, 0.55)
                                ctx.lineWidth = 2
                                ctx.setLineDash([5, 5])
                                ctx.beginPath()
                                ctx.moveTo(lx, by)
                                for (var t = 0.0; t <= 1.0; t += 0.02) {
                                    var x = lx + t * (rx - lx)
                                    var y = by - 4 * h * t * (1.0 - t)
                                    ctx.lineTo(x, y)
                                }
                                ctx.stroke()
                            }
                        }

                        Connections {
                            target: Theme
                            function onAccentChanged() { arcCanvas.requestPaint() }
                        }

                        // Sunrise Marker (Left)
                        Column {
                            x: arcContainer.leftX - width / 2
                            y: arcContainer.baseY + 6
                            spacing: 2

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 4
                                Image {
                                    width: 14; height: 14
                                    source: weatherRoot.sunriseSvg
                                    sourceSize: Qt.size(28, 28)
                                }
                                Text {
                                    text: weatherRoot.weatherData ? weatherRoot.weatherData.sunrise : "06:00 AM"
                                    color: "#f59e0b"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Sunrise"
                                color: Theme.alpha(Theme.foreground, 0.55)
                                font.family: "Outfit"
                                font.pixelSize: 10
                            }
                        }

                        // Sunset Marker (Right)
                        Column {
                            x: arcContainer.rightX - width / 2
                            y: arcContainer.baseY + 6
                            spacing: 2

                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 4
                                Image {
                                    width: 14; height: 14
                                    source: weatherRoot.sunsetSvg
                                    sourceSize: Qt.size(28, 28)
                                }
                                Text {
                                    text: weatherRoot.weatherData ? weatherRoot.weatherData.sunset : "06:00 PM"
                                    color: "#ef4444"
                                    font.family: "Outfit"
                                    font.pixelSize: 11
                                    font.weight: Font.DemiBold
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Sunset"
                                color: Theme.alpha(Theme.foreground, 0.55)
                                font.family: "Outfit"
                                font.pixelSize: 10
                            }
                        }

                        // Dynamic Gliding Celestial Orb
                        Rectangle {
                            id: celestialOrb
                            width: 20
                            height: 20
                            radius: 10
                            color: (weatherRoot.weatherData && !weatherRoot.weatherData.is_day) ? "#e2e8f0" : "#fbbf24"
                            border.width: 2
                            border.color: "#ffffff"

                            x: arcContainer.sunX - width / 2
                            y: arcContainer.sunY - height / 2

                            Behavior on x { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
                            Behavior on y { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }

                            // Ambient pulsing halo
                            Rectangle {
                                anchors.centerIn: parent
                                width: 38
                                height: 38
                                radius: 19
                                color: (weatherRoot.weatherData && !weatherRoot.weatherData.is_day)
                                    ? Qt.rgba(0.88, 0.92, 1.0, 0.22)
                                    : Qt.rgba(0.98, 0.75, 0.14, 0.25)

                                SequentialAnimation on scale {
                                    loops: Animation.Infinite
                                    running: true
                                    NumberAnimation { from: 0.9; to: 1.25; duration: 1800; easing.type: Easing.InOutSine }
                                    NumberAnimation { from: 1.25; to: 0.9; duration: 1800; easing.type: Easing.InOutSine }
                                }
                            }
                        }
                    }
                }
            }

            // ─────────────────────────────────────────────────────────────────
            // CARD 4: 2x2 ATMOSPHERIC METRICS GRID
            // ─────────────────────────────────────────────────────────────────
            Flow {
                width: parent.width
                spacing: 14

                // Metric 1: Wind & Direction
                Rectangle {
                    width: (parent.width - 14) / 2
                    height: 80
                    radius: 14
                    color: Theme.alpha(Theme.surface, 0.46)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    Row {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 14

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            source: weatherRoot.windSvg
                            sourceSize: Qt.size(48, 48)
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                text: "Wind & Direction"
                                color: Theme.alpha(Theme.foreground, 0.60)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                            Text {
                                text: (weatherRoot.weatherData && weatherRoot.weatherData.wind_speed !== "--")
                                    ? (weatherRoot.weatherData.wind_speed + " km/h " + weatherRoot.weatherData.wind_dir)
                                    : "--"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // Metric 2: Humidity & Moisture
                Rectangle {
                    width: (parent.width - 14) / 2
                    height: 80
                    radius: 14
                    color: Theme.alpha(Theme.surface, 0.46)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    Row {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 14

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            source: weatherRoot.dropSvg
                            sourceSize: Qt.size(48, 48)
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                text: "Air Moisture / Humidity"
                                color: Theme.alpha(Theme.foreground, 0.60)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                            Text {
                                text: (weatherRoot.weatherData && weatherRoot.weatherData.humidity !== "--")
                                    ? (weatherRoot.weatherData.humidity + "% Relative")
                                    : "--"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // Metric 3: Barometric Pressure
                Rectangle {
                    width: (parent.width - 14) / 2
                    height: 80
                    radius: 14
                    color: Theme.alpha(Theme.surface, 0.46)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    Row {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 14

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            source: weatherRoot.gaugeSvg
                            sourceSize: Qt.size(48, 48)
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                text: "Barometric Pressure"
                                color: Theme.alpha(Theme.foreground, 0.60)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                            Text {
                                text: (weatherRoot.weatherData && weatherRoot.weatherData.pressure !== "--")
                                    ? (weatherRoot.weatherData.pressure + " hPa")
                                    : "--"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }

                // Metric 4: Visibility & UV Index
                Rectangle {
                    width: (parent.width - 14) / 2
                    height: 80
                    radius: 14
                    color: Theme.alpha(Theme.surface, 0.46)
                    border.width: 1
                    border.color: Theme.alpha(Theme.foreground, 0.08)

                    Row {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 14

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            source: weatherRoot.eyeSvg
                            sourceSize: Qt.size(48, 48)
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 3
                            Text {
                                text: "Visibility & UV Index"
                                color: Theme.alpha(Theme.foreground, 0.60)
                                font.family: "Outfit"
                                font.pixelSize: 11
                            }
                            Text {
                                text: (weatherRoot.weatherData && weatherRoot.weatherData.visibility !== "--")
                                    ? (weatherRoot.weatherData.visibility + " km  •  UV: " + weatherRoot.weatherData.uv_index)
                                    : "--"
                                color: Theme.foreground
                                font.family: "Outfit"
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }

            // Bottom Spacing
            Item { width: parent.width; height: 24 }
        }
    }
}
