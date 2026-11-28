import QtQuick
import "."

Item {
    id: bridge

    property string theme: (typeof bar !== "undefined" && bar && bar.trailStyle) ? bar.trailStyle : "matrix"
    property bool reverse: false

    visible: theme !== "none" && width > 24
    height: 20
    clip: false

    // =========================================================================
    // THEME 1: MATRIX CYBER STREAM
    // =========================================================================
    Item {
        anchors.fill: parent
        visible: bridge.theme === "matrix"

        // Center hairline rail
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 1.2
            color: Theme.alpha(Theme.accent, 0.24)
        }

        // Static constellation nodes
        Rectangle {
            x: Math.round(parent.width * 0.28 - width / 2)
            anchors.verticalCenter: parent.verticalCenter
            width: 2.5; height: 2.5; radius: 1.25
            color: Theme.alpha(Theme.accent, 0.35)
        }
        Rectangle {
            x: Math.round(parent.width * 0.72 - width / 2)
            anchors.verticalCenter: parent.verticalCenter
            width: 2.5; height: 2.5; radius: 1.25
            color: Theme.alpha(Theme.accent, 0.35)
        }

        // Flowing cybernetic stream particles
        Item {
            id: matrixContainer
            anchors.fill: parent

            property real streamPhase: 0.0
            NumberAnimation on streamPhase {
                from: 0.0
                to: 1.0
                duration: 2200
                loops: Animation.Infinite
                running: bridge.visible && bridge.theme === "matrix"
                easing.type: Easing.Linear
            }

            Repeater {
                model: 3
                Item {
                    readonly property real offset: index * 0.333
                    readonly property real progress: (matrixContainer.streamPhase + offset) % 1.0
                    readonly property real nodeSpan: 22

                    x: bridge.reverse
                       ? ((1.0 - progress) * (bridge.width + nodeSpan) - nodeSpan)
                       : (progress * (bridge.width + nodeSpan) - nodeSpan)

                    anchors.verticalCenter: parent.verticalCenter
                    width: nodeSpan
                    height: 16

                    opacity: {
                        if (progress < 0.15) return progress / 0.15
                        if (progress > 0.85) return (1.0 - progress) / 0.15
                        return 1.0
                    }

                    // Outer halo
                    Rectangle {
                        anchors.centerIn: parent
                        width: (index % 2 === 0) ? 14 : 9
                        height: width
                        radius: width / 2
                        color: Theme.alpha(Theme.accent, (index % 2 === 0) ? 0.25 : 0.18)
                    }

                    // Energetic core
                    Rectangle {
                        anchors.centerIn: parent
                        width: (index % 2 === 0) ? 4 : 2.5
                        height: width
                        radius: width / 2
                        color: Theme.accent
                    }
                }
            }
        }
    }

    // =========================================================================
    // THEME 2: REALISTIC THUNDERSTORM (Jagged Forked Lightning & Sheet Glow)
    // =========================================================================
    Item {
        id: stormContainer
        anchors.fill: parent
        visible: bridge.theme === "thunder" || bridge.theme === "storm"

        property real simTime: 0.0
        property real boltTimer: 0.25         // countdown until next discharge (s)
        property string phase: "idle"         // "idle" | "leader" | "stroke1" | "dip" | "stroke2" | "decay"
        property real phaseTime: 0.0
        property real leaderDur: 0.085
        property real leaderProg: 0.0         // 0..1 ionized channel progress across gap
        property real strokeAlpha: 0.0        // active bolt core + corona intensity
        property real sheetFlash: 0.0         // diffuse cloud/corona ambient illumination
        property real sheetX: 0.5             // normalized flash epicentre

        property var mainBolt: []             // [{x, y}] normalized 0..1 across width, y in -1..1
        property var forkBolts: []            // [[{x, y}], ...] secondary branching forks
        property var wisps: []                // drifting dark storm vapor pockets
        property var rainDrops: []            // slanted fine wind-driven rain needles

        function _seedStorm() {
            var wArr = []
            for (var i = 0; i < 6; i++) {
                wArr.push({
                    x: (i + Math.random()) / 6.0,
                    y: 0.28 + Math.random() * 0.44,
                    rx: 0.14 + Math.random() * 0.14,
                    ry: 0.28 + Math.random() * 0.22,
                    spd: (0.045 + Math.random() * 0.04) * (bridge.reverse ? -1 : 1),
                    phase: Math.random() * 6.28
                })
            }
            stormContainer.wisps = wArr

            var rArr = []
            for (var r = 0; r < 14; r++) {
                rArr.push({
                    x: Math.random(),
                    y: Math.random(),
                    spd: 1.6 + Math.random() * 1.4,
                    len: 0.22 + Math.random() * 0.18
                })
            }
            stormContainer.rainDrops = rArr
        }

        // Midpoint-displacement fractal lightning path generator
        function _fractalDisplace(pts, iterations, amp) {
            var cur = pts
            var a = amp
            for (var it = 0; it < iterations; it++) {
                var nxt = [cur[0]]
                for (var i = 0; i < cur.length - 1; i++) {
                    var p0 = cur[i]
                    var p1 = cur[i + 1]
                    var mx = (p0.x + p1.x) * 0.5 + (Math.random() - 0.5) * 0.024
                    mx = Math.max(0.02, Math.min(0.98, mx))
                    // Smooth taper at island ends so bolts arc out of the dark sky cleanly
                    var edgeEnv = Math.min(1.0, Math.min(mx / 0.14, (1.0 - mx) / 0.14))
                    var my = (p0.y + p1.y) * 0.5 + (Math.random() - 0.5) * 2.15 * a * (0.20 + 0.80 * edgeEnv)
                    my = Math.max(-0.92, Math.min(0.92, my))
                    nxt.push({ x: mx, y: my })
                    nxt.push(p1)
                }
                cur = nxt
                a *= 0.62
            }
            return cur
        }

        function triggerBolt() {
            var yStart = (Math.random() - 0.5) * 0.24
            var yEnd = (Math.random() - 0.5) * 0.24
            var yMid = (Math.random() - 0.5) * 0.85
            var seedPts = bridge.reverse
                ? [{ x: 0.98, y: yEnd }, { x: 0.68, y: yMid * 0.8 }, { x: 0.32, y: -yMid * 0.65 }, { x: 0.02, y: yStart }]
                : [{ x: 0.02, y: yStart }, { x: 0.32, y: yMid * 0.8 }, { x: 0.68, y: -yMid * 0.65 }, { x: 0.98, y: yEnd }]

            var bolt = _fractalDisplace(seedPts, 4, 0.56)
            var forks = []
            var numForks = 3 + Math.floor(Math.random() * 2)
            var dirSign = bridge.reverse ? -1 : 1
            for (var f = 0; f < numForks; f++) {
                var idx = 3 + Math.floor(Math.random() * Math.max(1, bolt.length - 7))
                var anchor = bolt[idx]
                if (!anchor) continue
                var fSegs = [{ x: anchor.x, y: anchor.y }]
                var fx = anchor.x
                var fy = anchor.y
                var branchUp = (Math.random() > 0.5) ? 1 : -1
                if (anchor.y > 0.28) branchUp = -1
                else if (anchor.y < -0.28) branchUp = 1
                var bSteps = 3 + Math.floor(Math.random() * 3)
                for (var s = 0; s < bSteps; s++) {
                    fx += dirSign * (0.022 + Math.random() * 0.036)
                    fy += branchUp * (0.16 + Math.random() * 0.26) + (Math.random() - 0.5) * 0.16
                    if (fx < 0.04 || fx > 0.96) break
                    fSegs.push({ x: fx, y: Math.max(-0.92, Math.min(0.92, fy)) })
                }
                if (fSegs.length > 1) forks.push(fSegs)
            }

            stormContainer.mainBolt = bolt
            stormContainer.forkBolts = forks
            stormContainer.sheetX = 0.24 + Math.random() * 0.52
            stormContainer.phase = "leader"
            stormContainer.phaseTime = 0.0
            stormContainer.leaderDur = 0.065 + Math.random() * 0.035
            stormContainer.leaderProg = 0.10
            stormContainer.strokeAlpha = 0.45
            stormContainer.sheetFlash = 0.22
        }

        Component.onCompleted: {
            _seedStorm()
            if (visible) {
                if (bridge.reverse) {
                    stormContainer.phase = "idle"
                    stormContainer.boltTimer = 0.45
                } else {
                    triggerBolt()
                }
                stormCanvas.requestPaint()
            }
        }

        onVisibleChanged: {
            if (visible) {
                if (wisps.length === 0) _seedStorm()
                if (bridge.reverse) {
                    stormContainer.phase = "idle"
                    stormContainer.boltTimer = 0.45
                } else {
                    triggerBolt()
                }
                stormCanvas.requestPaint()
            }
        }

        Timer {
            interval: 33
            repeat: true
            running: bridge.visible && (bridge.theme === "thunder" || bridge.theme === "storm")
            onTriggered: {
                var dt = 0.033
                stormContainer.simTime += dt

                // Drift storm haze & slanted rain
                var wArr = stormContainer.wisps
                for (var i = 0; i < wArr.length; i++) {
                    wArr[i].x += wArr[i].spd * dt
                    if (wArr[i].x > 1.2) wArr[i].x = -0.2
                    else if (wArr[i].x < -0.2) wArr[i].x = 1.2
                }
                var rArr = stormContainer.rainDrops
                for (var r = 0; r < rArr.length; r++) {
                    rArr[r].y += rArr[r].spd * dt
                    rArr[r].x -= rArr[r].spd * 0.24 * dt
                    if (rArr[r].y > 1.25) { rArr[r].y = -0.2; rArr[r].x = Math.random() }
                    if (rArr[r].x < -0.1) rArr[r].x += 1.15
                }

                // Natural stepped-leader -> return-stroke -> dip -> restrike -> ionized fade timeline
                var ph = stormContainer.phase
                stormContainer.phaseTime += dt

                if (ph === "leader") {
                    stormContainer.leaderProg = Math.min(1.0, stormContainer.phaseTime / stormContainer.leaderDur)
                    stormContainer.strokeAlpha = 0.45 + stormContainer.leaderProg * 0.35
                    stormContainer.sheetFlash = 0.18 + stormContainer.leaderProg * 0.24
                    if (stormContainer.phaseTime >= stormContainer.leaderDur) {
                        stormContainer.phase = "stroke1"
                        stormContainer.phaseTime = 0.0
                        stormContainer.leaderProg = 1.0
                        stormContainer.strokeAlpha = 1.0
                        stormContainer.sheetFlash = 1.0
                    }
                } else if (ph === "stroke1") {
                    stormContainer.strokeAlpha = Math.max(0.42, 1.0 - stormContainer.phaseTime * 4.2)
                    stormContainer.sheetFlash = Math.max(0.32, 1.0 - stormContainer.phaseTime * 4.5)
                    if (stormContainer.phaseTime >= 0.125) {
                        stormContainer.phase = "dip"
                        stormContainer.phaseTime = 0.0
                        stormContainer.strokeAlpha = 0.18
                        stormContainer.sheetFlash = 0.14
                    }
                } else if (ph === "dip") {
                    if (stormContainer.phaseTime >= 0.060) {
                        stormContainer.phase = "stroke2"
                        stormContainer.phaseTime = 0.0
                        stormContainer.strokeAlpha = 0.96
                        stormContainer.sheetFlash = 0.85
                    }
                } else if (ph === "stroke2") {
                    stormContainer.strokeAlpha = Math.max(0.0, 0.96 - stormContainer.phaseTime * 3.4)
                    stormContainer.sheetFlash = Math.max(0.0, 0.85 - stormContainer.phaseTime * 3.1)
                    if (stormContainer.phaseTime >= 0.27) {
                        stormContainer.phase = "idle"
                        stormContainer.phaseTime = 0.0
                        stormContainer.strokeAlpha = 0.0
                        stormContainer.sheetFlash = 0.0
                        stormContainer.boltTimer = 0.55 + Math.random() * 1.45
                    }
                } else {
                    // Calm interval with occasional distant cloud sheet rumble
                    stormContainer.boltTimer -= dt
                    if (Math.random() < 0.022 && stormContainer.sheetFlash < 0.05) {
                        stormContainer.sheetFlash = 0.28
                        stormContainer.sheetX = 0.18 + Math.random() * 0.64
                    } else {
                        stormContainer.sheetFlash = Math.max(0.0, stormContainer.sheetFlash - dt * 1.8)
                    }
                    if (stormContainer.boltTimer <= 0.0) {
                        stormContainer.triggerBolt()
                    }
                }

                stormCanvas.requestPaint()
            }
        }

        Canvas {
            id: stormCanvas
            anchors.fill: parent
            antialiasing: true
            smooth: true

            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                var w = width
                var h = height
                if (w <= 12 || h <= 6) return

                var cy = h * 0.5
                var flash = stormContainer.sheetFlash

                // 1. Feather-soft storm cloud wisps (never hard rectangular edges)
                var wisps = stormContainer.wisps
                for (var wi = 0; wi < wisps.length; wi++) {
                    var wp = wisps[wi]
                    var wx = wp.x * w
                    var wy = cy + (wp.y - 0.5) * h * 0.25
                    var edgeFade = Math.min(1.0, Math.min(wp.x / 0.18, (1.0 - wp.x) / 0.18))
                    if (edgeFade <= 0.01) continue
                    var wr = Math.min(h * 0.9, wp.rx * w * 0.45)
                    var dist = Math.abs(wp.x - stormContainer.sheetX)
                    var lit = Math.max(0.0, 1.0 - dist * 1.9) * flash
                    var wAlpha = (0.04 + lit * 0.26) * edgeFade
                    var wGrad = ctx.createRadialGradient(wx, wy, 0, wx, wy, wr)
                    wGrad.addColorStop(0.0, Theme.alpha(Theme.accent, wAlpha))
                    wGrad.addColorStop(0.55, Theme.alpha(Theme.secondary, wAlpha * 0.45))
                    wGrad.addColorStop(1.0, "transparent")
                    ctx.fillStyle = wGrad
                    ctx.beginPath()
                    ctx.arc(wx, wy, wr, 0, Math.PI * 2)
                    ctx.fill()
                }

                // Soft feathered sheet flash illumination (circular radial gradient — zero rect box clipping)
                if (flash > 0.02) {
                    var fx = stormContainer.sheetX * w
                    var fRad = Math.min(h * 1.4, w * 0.42)
                    var fGrad = ctx.createRadialGradient(fx, cy, 0, fx, cy, fRad)
                    fGrad.addColorStop(0.0, Qt.rgba(0.88, 0.95, 1.0, flash * 0.30))
                    fGrad.addColorStop(0.42, Theme.alpha(Theme.accent, flash * 0.22))
                    fGrad.addColorStop(1.0, "transparent")
                    ctx.fillStyle = fGrad
                    ctx.beginPath()
                    ctx.arc(fx, cy, fRad, 0, Math.PI * 2)
                    ctx.fill()
                }

                // 2. Wind-slanted fine storm rain streaks faded softly near island ends
                var rain = stormContainer.rainDrops
                ctx.lineWidth = 0.85
                ctx.lineCap = "round"
                var rainAlpha = 0.08 + flash * 0.26
                ctx.strokeStyle = Theme.alpha(Theme.foreground, rainAlpha)
                ctx.beginPath()
                for (var ri = 0; ri < rain.length; ri++) {
                    var rd = rain[ri]
                    if (rd.x < 0.05 || rd.x > 0.95) continue
                    var rx = rd.x * w
                    var ry = 2 + rd.y * (h - 6)
                    var rdx = -rd.len * h * 0.30
                    var rdy = Math.min(5.0, rd.len * h)
                    ctx.moveTo(rx, ry)
                    ctx.lineTo(rx + rdx, ry + rdy)
                }
                ctx.stroke()

                // 3. Static charge micro-sparkle right before firing
                if (stormContainer.phase === "idle" && stormContainer.boltTimer < 0.28) {
                    var edgeX = bridge.reverse ? (w - 6) : 6
                    var chargeAlpha = (1.0 - stormContainer.boltTimer / 0.28) * 0.60
                    var cg = ctx.createRadialGradient(edgeX, cy, 0, edgeX, cy, 8)
                    cg.addColorStop(0.0, Qt.rgba(1.0, 1.0, 1.0, chargeAlpha))
                    cg.addColorStop(0.45, Theme.alpha(Theme.accent, chargeAlpha * 0.55))
                    cg.addColorStop(1.0, "transparent")
                    ctx.fillStyle = cg
                    ctx.beginPath()
                    ctx.arc(edgeX, cy, 8, 0, Math.PI * 2)
                    ctx.fill()
                }

                // 4. Stepped-leader & Branched Return-Stroke Lightning Bolt
                var alpha = stormContainer.strokeAlpha
                var bolt = stormContainer.mainBolt
                if (alpha > 0.02 && bolt && bolt.length > 1) {
                    var maxVert = Math.max(2, Math.floor(bolt.length * stormContainer.leaderProg))
                    var yScale = (h * 0.44)

                    function traceSeg(arr, limit) {
                        ctx.beginPath()
                        var lim = Math.min(limit, arr.length)
                        ctx.moveTo(arr[0].x * w, cy + arr[0].y * yScale)
                        for (var k = 1; k < lim; k++) {
                            ctx.lineTo(arr[k].x * w, cy + arr[k].y * yScale)
                        }
                        ctx.stroke()
                    }

                    ctx.save()
                    ctx.lineCap = "round"
                    ctx.lineJoin = "miter"

                    // Outer plasma corona
                    ctx.strokeStyle = Theme.alpha(Theme.accent, alpha * 0.46)
                    ctx.lineWidth = 6.2
                    traceSeg(bolt, maxVert)

                    // Mid sky-electric ionized bloom
                    ctx.strokeStyle = Qt.rgba(0.68, 0.86, 1.0, alpha * 0.62)
                    ctx.lineWidth = 2.8
                    traceSeg(bolt, maxVert)

                    // Branch forks (only visible once stepped leader passes their root x)
                    var forks = stormContainer.forkBolts
                    for (var fi = 0; fi < forks.length; fi++) {
                        var fb = forks[fi]
                        if (!fb || fb.length < 2) continue
                        var rootFrac = bridge.reverse ? (1.0 - fb[0].x) : fb[0].x
                        if (stormContainer.leaderProg + 0.04 >= rootFrac) {
                            ctx.strokeStyle = Theme.alpha(Theme.accent, alpha * 0.44)
                            ctx.lineWidth = 2.8
                            traceSeg(fb, fb.length)
                            ctx.strokeStyle = Qt.rgba(0.94, 0.98, 1.0, alpha * 0.88)
                            ctx.lineWidth = 1.05
                            traceSeg(fb, fb.length)
                        }
                    }

                    // Blinding incandescent bolt core
                    ctx.strokeStyle = Qt.rgba(1.0, 1.0, 1.0, Math.min(1.0, alpha))
                    ctx.lineWidth = 1.55
                    traceSeg(bolt, maxVert)

                    // Stepped-leader bright tip ion head while propagating across the gap
                    if (stormContainer.phase === "leader" && maxVert > 1 && maxVert <= bolt.length) {
                        var tip = bolt[maxVert - 1]
                        var tx = tip.x * w
                        var ty = cy + tip.y * yScale
                        var tg = ctx.createRadialGradient(tx, ty, 0, tx, ty, 7)
                        tg.addColorStop(0.0, Qt.rgba(1.0, 1.0, 1.0, 0.98))
                        tg.addColorStop(0.4, Theme.alpha(Theme.accent, 0.72))
                        tg.addColorStop(1.0, "transparent")
                        ctx.fillStyle = tg
                        ctx.beginPath()
                        ctx.arc(tx, ty, 7, 0, Math.PI * 2)
                        ctx.fill()
                    }

                    ctx.restore()
                }
            }
        }
    }
}
