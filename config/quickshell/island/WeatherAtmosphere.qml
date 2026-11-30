import QtQuick
import "."

Item {
    id: root

    property bool active: false
    property string category: "sunny"
    property string weatherCode: "0"
    property string conditionText: ""
    property bool isDay: true
    property string mode: "compact" // "compact" | "backdrop"

    readonly property string normalizedMode: {
        var cat = (root.category || "").toLowerCase()
        if (cat.indexOf("thunder") !== -1 || cat.indexOf("storm") !== -1) return "thunder"
        if (cat.indexOf("snow") !== -1 || cat.indexOf("ice") !== -1 || cat.indexOf("blizzard") !== -1 || cat.indexOf("sleet") !== -1 || cat.indexOf("freez") !== -1) return "snow"
        if (cat.indexOf("rain") !== -1 || cat.indexOf("drizzle") !== -1 || cat.indexOf("shower") !== -1) return "rain"
        if (cat.indexOf("fog") !== -1 || cat.indexOf("mist") !== -1 || cat.indexOf("haze") !== -1) return "fog"
        if (cat.indexOf("cloud") !== -1 || cat.indexOf("overcast") !== -1) return "cloudy"
        return root.isDay ? "sunny" : "clear_night"
    }

    readonly property bool isDrizzle: (root.conditionText || "").toLowerCase().indexOf("drizzle") !== -1
    readonly property bool isPartlyCloudy: root.weatherCode === "2" || (root.conditionText || "").toLowerCase().indexOf("part") !== -1

    property real simTime: 0.0
    property real flashAlpha: 0.0
    property real secondaryFlash: 0.0
    property real flashCenterX: 0.55
    property real flashCenterY: 0.25
    property real nextFlashAt: 1.4
    property var activeBolt: []
    property var boltBranches: []
    property var _particles: []
    property var _clouds: []
    property var _mistBanks: []
    property var _splashes: []
    property var _stars: []
    property var _glassDrops: []
    property var _rays: []

    function _hash(n) {
        var x = Math.sin(n * 127.1 + 311.7) * 43758.5453123
        return x - Math.floor(x)
    }

    function seedScene() {
        var isBd = (root.mode === "backdrop")

        // Deterministic atmospheric particles (rain streaks across 3 depth layers / snow depth bokeh / sunlit dust)
        var p = []
        var count = isBd ? 110 : 54
        for (var i = 0; i < count; i++) {
            var r1 = _hash(i * 3 + 1)
            var r2 = _hash(i * 3 + 2)
            var r3 = _hash(i * 3 + 3)
            var r4 = _hash(i * 7 + 5)
            // Layer 0: far fine, Layer 1: mid crisp, Layer 2: near out-of-focus bokeh / heavy drops
            var layer = (r4 > 0.84) ? 2 : ((r4 > 0.38) ? 1 : 0)
            p.push({
                x: r1,
                y: r2,
                depth: layer === 2 ? (0.85 + r3 * 0.15) : (layer === 1 ? (0.45 + r3 * 0.35) : (0.15 + r3 * 0.25)),
                layer: layer,
                phase: r2 * 6.28318,
                freq: 0.7 + r3 * 1.4,
                sizeSeed: r4
            })
        }
        root._particles = p

        // Volumetric multi-lobe cloud formations (organic puff clusters)
        var cl = []
        var cCount = isBd ? 7 : 4
        for (var c = 0; c < cCount; c++) {
            var cr1 = _hash(c * 13 + 7)
            var cr2 = _hash(c * 13 + 11)
            var puffs = []
            var puffCount = 9
            for (var pf = 0; pf < puffCount; pf++) {
                var px = (pf / (puffCount - 1) - 0.5) * 0.85 + (_hash(c * 40 + pf) - 0.5) * 0.14
                var py = (_hash(c * 40 + pf + 19) - 0.52) * 0.36 - Math.cos(px * 2.2) * 0.12
                var pr = 0.22 + _hash(c * 40 + pf + 31) * 0.24
                puffs.push({ dx: px, dy: py, r: pr, shade: _hash(c * 40 + pf + 47) })
            }
            cl.push({
                x: cr1,
                y: (isBd ? 0.08 : 0.14) + (c / Math.max(1, cCount - 1)) * (isBd ? 0.34 : 0.52),
                scale: (0.75 + cr2 * 0.65) * (isBd ? 1.0 : 0.55),
                speed: 0.008 + cr2 * 0.014,
                opacity: 0.65 + (c % 2) * 0.25,
                puffs: puffs
            })
        }
        root._clouds = cl

        // Soft Gaussian mist banks for Fog condition
        var mb = []
        var mCount = isBd ? 22 : 12
        for (var m = 0; m < mCount; m++) {
            mb.push({
                x: _hash(m * 11 + 3),
                y: 0.15 + _hash(m * 11 + 5) * 0.78,
                rx: 0.24 + _hash(m * 11 + 7) * 0.26,
                ry: 0.09 + _hash(m * 11 + 9) * 0.12,
                speed: ((m % 2 === 0) ? 1 : -1) * (0.012 + _hash(m * 11 + 13) * 0.022),
                alpha: 0.08 + _hash(m * 11 + 15) * 0.10,
                phase: _hash(m * 11 + 17) * 6.283
            })
        }
        root._mistBanks = mb

        // Surface splash crowns & spray particles
        var sp = []
        var sCount = isBd ? 16 : 9
        for (var s = 0; s < sCount; s++) {
            sp.push({
                x: _hash(s * 17 + 1),
                y: 0.80 + _hash(s * 17 + 2) * 0.17,
                t: s / sCount
            })
        }
        root._splashes = sp

        // Scintillating stars with Kelvin color tint (warm/blue/white)
        var st = []
        var stCount = isBd ? 75 : 34
        for (var k = 0; k < stCount; k++) {
            var tint = _hash(k * 9 + 4)
            st.push({
                x: _hash(k * 9 + 1),
                y: _hash(k * 9 + 2) * (isBd ? 0.72 : 0.85),
                phase: _hash(k * 9 + 3) * 6.283,
                size: 0.55 + Math.pow(_hash(k * 9 + 5), 2.0) * 1.45,
                rgb: tint > 0.72 ? "191, 219, 254" : (tint < 0.22 ? "254, 240, 218" : "248, 250, 252")
            })
        }
        root._stars = st

        // Crepuscular sunlight rays (soft varied shafts)
        var ry = []
        var rayCount = isBd ? 6 : 4
        for (var q = 0; q < rayCount; q++) {
            ry.push({
                angleOffset: (q - (rayCount - 1) / 2.0) * 0.13 + (_hash(q * 5 + 1) - 0.5) * 0.04,
                spread: 0.04 + _hash(q * 5 + 2) * 0.055,
                alpha: 0.035 + _hash(q * 5 + 3) * 0.045,
                phase: _hash(q * 5 + 4) * 6.283
            })
        }
        root._rays = ry

        // Photorealistic window water layers: bokeh foreground drops, micro condensation mist, teardrops & tricklers
        var gd = []
        var gdCount = isBd ? 84 : 18
        var tricklerMax = isBd ? 7 : 2
        var bokehMax = isBd ? (tricklerMax + 9) : tricklerMax
        var mistStart = isBd ? 28 : 8
        for (var d = 0; d < gdCount; d++) {
            var isTrickler = d < tricklerMax
            var isBokeh = !isTrickler && d < bokehMax
            var isMist = d >= mistStart
            var rad = isBokeh
                ? (8.5 + _hash(d * 19 + 4) * 9.5)
                : (isMist ? (0.55 + _hash(d * 19 + 4) * 0.85) : (isTrickler ? (2.2 + _hash(d * 19 + 4) * 1.4) : (1.5 + _hash(d * 19 + 4) * 1.6)))
            gd.push({
                x: 0.03 + _hash(d * 19 + 1) * 0.94,
                y: _hash(d * 19 + 2),
                speed: isTrickler ? (0.042 + _hash(d * 19 + 3) * 0.068) : 0.0,
                pauseTimer: 0.0,
                radius: rad,
                trickler: isTrickler,
                bokeh: isBokeh,
                mist: isMist,
                wobblePhase: _hash(d * 19 + 5) * 6.283,
                trailLen: 0.025 + _hash(d * 19 + 6) * 0.06,
                opacityScale: 0.65 + _hash(d * 19 + 7) * 0.35
            })
        }
        root._glassDrops = gd
    }

    function generateBolt() {
        var startX = 0.25 + Math.random() * 0.55
        var startY = root.mode === "backdrop" ? 0.14 : 0.10
        var curX = startX
        var curY = startY
        var segs = [{ x: curX, y: curY }]
        var branches = []

        var steps = 11
        var targetDepth = root.mode === "backdrop" ? 0.68 : 0.85
        for (var i = 1; i <= steps; i++) {
            curX += (Math.random() - 0.48) * 0.055
            curY = startY + (i / steps) * (targetDepth - startY)
            segs.push({ x: curX, y: curY })

            if (i >= 2 && i <= 8 && Math.random() > 0.35) {
                var bx = curX
                var by = curY
                var bSegs = [{ x: bx, y: by }]
                var dir = (Math.random() > 0.5) ? 1 : -1
                var bLen = 3 + Math.floor(Math.random() * 3)
                for (var j = 1; j <= bLen; j++) {
                    bx += dir * (0.015 + Math.random() * 0.032)
                    by += 0.035 + Math.random() * 0.04
                    bSegs.push({ x: bx, y: by })
                }
                branches.push(bSegs)
            }
        }
        root.flashCenterX = startX
        root.flashCenterY = startY + 0.08
        root.activeBolt = segs
        root.boltBranches = branches
        root.flashAlpha = 1.0
        root.secondaryFlash = 0.65
    }

    Component.onCompleted: {
        root.seedScene()
        atmosCanvas.requestPaint()
    }

    onNormalizedModeChanged: atmosCanvas.requestPaint()
    onIsDayChanged: atmosCanvas.requestPaint()
    onWidthChanged: if (width > 0) atmosCanvas.requestPaint()
    onHeightChanged: if (height > 0) atmosCanvas.requestPaint()

    Timer {
        id: stepTimer
        interval: 33
        repeat: true
        running: root.active && root.visible && root.width > 0 && root.height > 0
        onTriggered: {
            var dt = 0.033
            root.simTime += dt
            var mode = root.normalizedMode
            var p = root._particles

            if (mode === "rain" || mode === "thunder") {
                var speedMul = (mode === "thunder") ? 1.55 : (root.isDrizzle ? 0.60 : 1.15)
                for (var i = 0; i < p.length; i++) {
                    var item = p[i]
                    var stepY = dt * (0.75 + item.depth * 1.45) * speedMul
                    item.y += stepY
                    item.x -= stepY * 0.19
                    if (item.y > 1.12) {
                        item.y = -0.14
                        item.x = ((item.x + 1.29) % 1.18)
                    }
                    if (item.x < -0.12) item.x += 1.20
                }
                var sp = root._splashes
                for (var r = 0; r < sp.length; r++) {
                    sp[r].t += dt * 1.8
                    if (sp[r].t >= 1.0) {
                        sp[r].t = 0.0
                        sp[r].x = 0.05 + _hash(Math.floor(root.simTime * 30) + r * 7) * 0.90
                    }
                }
                var gd = root._glassDrops
                for (var g = 0; g < gd.length; g++) {
                    var dr = gd[g]
                    if (dr.trickler) {
                        if (dr.pauseTimer > 0) {
                            dr.pauseTimer -= dt
                        } else {
                            // Variable organic trickle speed with brief surface-tension stops
                            var v = dr.speed * (0.65 + 0.55 * Math.sin(root.simTime * 2.2 + dr.wobblePhase))
                            dr.y += dt * v
                            dr.x += Math.sin(dr.y * 28.0 + dr.wobblePhase) * dt * 0.012
                            if (Math.sin(root.simTime * 5.0 + dr.wobblePhase) > 0.985) {
                                dr.pauseTimer = 0.25 + _hash(g + Math.floor(root.simTime)) * 0.45
                            }
                            if (dr.y > 1.08) {
                                dr.y = -0.06
                                dr.x = 0.06 + _hash(g * 31 + Math.floor(root.simTime * 10)) * 0.88
                            }
                        }
                    }
                }
            } else if (mode === "snow") {
                for (var s = 0; s < p.length; s++) {
                    var fl = p[s]
                    fl.y += dt * (0.06 + fl.depth * 0.22)
                    // Natural gust turbulence + organic sway
                    var windGust = 0.025 + 0.020 * Math.sin(root.simTime * 0.35)
                    fl.x += dt * windGust + Math.sin(root.simTime * fl.freq + fl.phase) * dt * (0.025 + fl.depth * 0.035)
                    if (fl.y > 1.08) {
                        fl.y = -0.08
                        fl.x = _hash(s * 17 + Math.floor(root.simTime * 13))
                    }
                    if (fl.x > 1.08) fl.x -= 1.12
                }
            } else if (mode === "sunny") {
                for (var m = 0; m < p.length; m++) {
                    var mote = p[m]
                    mote.y -= dt * (0.018 + mote.depth * 0.032)
                    mote.x += Math.sin(root.simTime * 0.7 + mote.phase) * dt * 0.010
                    if (mote.y < -0.05) mote.y = 1.05
                }
            }

            if (mode === "cloudy" || mode === "thunder") {
                var cl = root._clouds
                for (var c = 0; c < cl.length; c++) {
                    cl[c].x += dt * cl[c].speed * (mode === "thunder" ? 1.8 : 1.0)
                    if (cl[c].x > 1.35) cl[c].x = -0.35
                }
            }

            if (mode === "fog") {
                var mb = root._mistBanks
                for (var b = 0; b < mb.length; b++) {
                    mb[b].x += dt * mb[b].speed
                    if (mb[b].x > 1.35) mb[b].x = -0.35
                    if (mb[b].x < -0.35) mb[b].x = 1.35
                }
            }

            if (mode === "thunder") {
                if (root.flashAlpha > 0.005) {
                    root.flashAlpha = Math.max(0.0, root.flashAlpha - dt * 3.8)
                }
                if (root.secondaryFlash > 0.005) {
                    root.secondaryFlash = Math.max(0.0, root.secondaryFlash - dt * 2.1)
                }
                if (root.simTime >= root.nextFlashAt) {
                    root.generateBolt()
                    root.nextFlashAt = root.simTime + 2.6 + Math.random() * 3.2
                }
            } else {
                root.flashAlpha = 0.0
                root.secondaryFlash = 0.0
            }

            atmosCanvas.requestPaint()
        }
    }

    Canvas {
        id: atmosCanvas
        anchors.fill: parent

        function drawVolumetricCloud(ctx, w, h, cloud, isDarkStorm, litFlash, flashX, flashY) {
            var cx = cloud.x * w
            var cy = cloud.y * h
            var baseSpan = w * 0.42 * cloud.scale
            var puffs = cloud.puffs

            for (var i = 0; i < puffs.length; i++) {
                var pf = puffs[i]
                var px = cx + pf.dx * baseSpan
                var py = cy + pf.dy * baseSpan * 0.55
                var pr = pf.r * baseSpan

                if (px + pr < -20 || px - pr > w + 20) continue

                var g = ctx.createRadialGradient(px, py - pr * 0.18, pr * 0.08, px, py, pr)
                if (isDarkStorm) {
                    // Check proximity to internal lightning source
                    var distSq = Math.pow((px / w) - flashX, 2) + Math.pow((py / h) - flashY, 2)
                    var proxLit = litFlash * Math.max(0.0, 1.0 - distSq * 6.5)
                    var litCore = Math.min(0.65, 0.08 + proxLit * 0.72)
                    var midOp = 0.28 + cloud.opacity * 0.22
                    g.addColorStop(0.0, "rgba(" + Math.round(95 + proxLit * 135) + ", " + Math.round(110 + proxLit * 130) + ", " + Math.round(145 + proxLit * 110) + ", " + litCore.toFixed(3) + ")")
                    g.addColorStop(0.45, "rgba(22, 30, 46, " + midOp.toFixed(3) + ")")
                    g.addColorStop(1.0, "rgba(10, 15, 26, 0.0)")
                } else {
                    // Soft sunlit silver top puff fading into humid cool slate base
                    var hiOp = (0.14 + pf.shade * 0.12) * cloud.opacity
                    var midOp2 = (0.09 + (1.0 - pf.shade) * 0.08) * cloud.opacity
                    g.addColorStop(0.0, "rgba(226, 232, 240, " + hiOp.toFixed(3) + ")")
                    g.addColorStop(0.42, "rgba(100, 116, 139, " + midOp2.toFixed(3) + ")")
                    g.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                }
                ctx.fillStyle = g
                ctx.beginPath()
                ctx.arc(px, py, pr, 0, 2 * Math.PI)
                ctx.fill()
            }
        }

        function drawBoltPath(ctx, pts, w, h) {
            if (!pts || pts.length < 2) return
            ctx.beginPath()
            ctx.moveTo(pts[0].x * w, pts[0].y * h)
            for (var i = 1; i < pts.length; i++) {
                ctx.lineTo(pts[i].x * w, pts[i].y * h)
            }
            ctx.stroke()
        }

        function traceTeardrop(ctx, gx, gy, r) {
            ctx.beginPath()
            ctx.moveTo(gx, gy - r * 1.18)
            ctx.bezierCurveTo(gx + r * 0.72, gy - r * 0.45, gx + r * 1.04, gy + r * 0.20, gx + r * 0.92, gy + r * 0.62)
            ctx.bezierCurveTo(gx + r * 0.76, gy + r * 1.12, gx - r * 0.76, gy + r * 1.12, gx - r * 0.92, gy + r * 0.62)
            ctx.bezierCurveTo(gx - r * 1.04, gy + r * 0.20, gx - r * 0.72, gy - r * 0.45, gx, gy - r * 1.18)
            ctx.closePath()
        }

        function drawGlassDroplet(ctx, gx, gy, r, isBokeh, isMist, opScale) {
            if (isMist) {
                var ma = 0.14 * opScale
                var mGrad = ctx.createRadialGradient(gx, gy + r * 0.25, 0, gx, gy, r * 1.25)
                mGrad.addColorStop(0.0, "rgba(186, 224, 250, " + ma.toFixed(3) + ")")
                mGrad.addColorStop(0.65, "rgba(148, 163, 184, " + (ma * 0.35).toFixed(3) + ")")
                mGrad.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                ctx.fillStyle = mGrad
                ctx.beginPath()
                ctx.arc(gx, gy, r * 1.25, 0, 2 * Math.PI)
                ctx.fill()
                return
            }

            if (isBokeh) {
                // Out-of-focus foreground lens water drop (blurred edges, zero crisp rim)
                var ba = 0.085 * opScale
                var bGrad = ctx.createRadialGradient(gx, gy + r * 0.18, r * 0.15, gx, gy, r)
                bGrad.addColorStop(0.0, "rgba(148, 184, 220, " + (ba * 0.35).toFixed(3) + ")")
                bGrad.addColorStop(0.58, "rgba(186, 224, 252, " + ba.toFixed(3) + ")")
                bGrad.addColorStop(0.84, "rgba(224, 242, 254, " + (ba * 0.75).toFixed(3) + ")")
                bGrad.addColorStop(1.0, "rgba(186, 230, 253, 0.0)")
                ctx.fillStyle = bGrad
                ctx.beginPath()
                ctx.arc(gx, gy, r, 0, 2 * Math.PI)
                ctx.fill()

                // Soft blurred inner caustic highlight shifted downward
                var cGrad = ctx.createRadialGradient(gx + r * 0.12, gy + r * 0.42, 0, gx + r * 0.12, gy + r * 0.42, r * 0.48)
                cGrad.addColorStop(0.0, "rgba(224, 242, 254, " + (ba * 1.25).toFixed(3) + ")")
                cGrad.addColorStop(1.0, "rgba(224, 242, 254, 0.0)")
                ctx.fillStyle = cGrad
                ctx.beginPath()
                ctx.arc(gx + r * 0.12, gy + r * 0.42, r * 0.48, 0, 2 * Math.PI)
                ctx.fill()
                return
            }

            // Sharp clinging / trickling water teardrop (90%+ transparent optical lens)
            // 1. Soft directional gravity contact shadow below drop
            var shGrad = ctx.createRadialGradient(gx, gy + r * 0.55, r * 0.1, gx, gy + r * 0.55, r * 1.15)
            shGrad.addColorStop(0.0, "rgba(0, 0, 0, 0.22)")
            shGrad.addColorStop(1.0, "rgba(0, 0, 0, 0.0)")
            ctx.fillStyle = shGrad
            ctx.beginPath()
            ctx.arc(gx, gy + r * 0.55, r * 1.15, 0, 2 * Math.PI)
            ctx.fill()

            // 2. Transparent optical teardrop refraction fill (dark upper internal shadow -> soft lower sky glow)
            traceTeardrop(ctx, gx, gy, r)
            var tGrad = ctx.createLinearGradient(gx, gy - r * 1.1, gx, gy + r * 1.0)
            tGrad.addColorStop(0.0, "rgba(4, 8, 16, 0.24)")
            tGrad.addColorStop(0.45, "rgba(15, 23, 42, 0.05)")
            tGrad.addColorStop(0.78, "rgba(165, 212, 248, " + (0.18 * opScale).toFixed(3) + ")")
            tGrad.addColorStop(1.0, "rgba(224, 242, 254, " + (0.28 * opScale).toFixed(3) + ")")
            ctx.fillStyle = tGrad
            ctx.fill()

            // 3. Hair-thin translucent surface edge tension highlight
            ctx.strokeStyle = "rgba(205, 232, 252, " + (0.18 * opScale).toFixed(3) + ")"
            ctx.lineWidth = 0.55
            ctx.stroke()

            // 4. Tiny soft top specular glint
            ctx.fillStyle = "rgba(248, 250, 252, " + (0.48 * opScale).toFixed(3) + ")"
            ctx.beginPath()
            ctx.arc(gx - r * 0.24, gy - r * 0.34, Math.max(0.45, r * 0.14), 0, 2 * Math.PI)
            ctx.fill()
        }

        onPaint: {
            var ctx = getContext("2d")
            if (!ctx) return
            var w = width
            var h = height
            if (w <= 0 || h <= 0) return

            ctx.save()
            ctx.clearRect(0, 0, w, h)

            var mode = root.normalizedMode
            var t = root.simTime
            var isBackdrop = (root.mode === "backdrop")

            if (mode === "sunny") {
                // 1. Realistic Sky Atmospheric Scattering Gradient (Daylight Cobalt -> Warm Horizon)
                var sx = w * (isBackdrop ? 0.85 : 0.82)
                var sy = h * (isBackdrop ? 0.14 : 0.28)
                var maxR = Math.max(w, h) * (isBackdrop ? 0.55 : 0.72)

                var skyWash = ctx.createRadialGradient(sx, sy, 0, sx, sy, maxR * 1.45)
                skyWash.addColorStop(0.0, "rgba(255, 245, 214, 0.26)")
                skyWash.addColorStop(0.28, "rgba(251, 191, 36, 0.12)")
                skyWash.addColorStop(0.60, "rgba(56, 189, 248, 0.05)")
                skyWash.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                ctx.fillStyle = skyWash
                ctx.fillRect(0, 0, w, h)

                // 2. Smooth Natural Solar Bloom & Overexposed Photosphere Core (Zero hard circles/dashes)
                var coreR = isBackdrop ? 64 : 38
                var disc = ctx.createRadialGradient(sx, sy, 0, sx, sy, coreR * 2.4)
                disc.addColorStop(0.0, "rgba(255, 253, 246, 0.92)")
                disc.addColorStop(0.16, "rgba(254, 240, 138, 0.62)")
                disc.addColorStop(0.36, "rgba(251, 191, 36, 0.20)")
                disc.addColorStop(0.70, "rgba(245, 158, 11, 0.05)")
                disc.addColorStop(1.0, "rgba(245, 158, 11, 0.0)")
                ctx.fillStyle = disc
                ctx.beginPath()
                ctx.arc(sx, sy, coreR * 2.4, 0, 2 * Math.PI)
                ctx.fill()

                // 3. Soft Crepuscular God-Rays drifting gently across atmosphere
                var rays = root._rays
                var rayLen = Math.max(w, h) * 1.35
                for (var q = 0; q < rays.length; q++) {
                    var ry = rays[q]
                    var angle = 2.45 + ry.angleOffset + Math.sin(t * 0.18 + ry.phase) * 0.025
                    var op = ry.alpha * (0.75 + 0.25 * Math.sin(t * 0.4 + ry.phase))
                    ctx.save()
                    ctx.translate(sx, sy)
                    ctx.rotate(angle)
                    var rGrad = ctx.createLinearGradient(0, 0, rayLen, 0)
                    rGrad.addColorStop(0.0, "rgba(254, 243, 199, " + (op * 1.4).toFixed(3) + ")")
                    rGrad.addColorStop(0.5, "rgba(253, 224, 71, " + (op * 0.5).toFixed(3) + ")")
                    rGrad.addColorStop(1.0, "rgba(251, 191, 36, 0.0)")
                    ctx.fillStyle = rGrad
                    ctx.beginPath()
                    ctx.moveTo(0, -6)
                    ctx.lineTo(rayLen, -rayLen * ry.spread)
                    ctx.lineTo(rayLen, rayLen * ry.spread)
                    ctx.lineTo(0, 6)
                    ctx.closePath()
                    ctx.fill()
                    ctx.restore()
                }

                // 4. Subtle Optical Lens Flare Bokeh along optical axis
                var centerX = w * 0.5
                var centerY = h * 0.5
                var dx = centerX - sx
                var dy = centerY - sy
                var flareStops = [
                    { f: 0.55, r: isBackdrop ? 28 : 14, col: "rgba(253, 224, 71, 0.045)" },
                    { f: 0.92, r: isBackdrop ? 16 : 9, col: "rgba(186, 230, 253, 0.05)" },
                    { f: 1.38, r: isBackdrop ? 42 : 20, col: "rgba(251, 146, 60, 0.035)" }
                ]
                for (var fl = 0; fl < flareStops.length; fl++) {
                    var fs = flareStops[fl]
                    ctx.fillStyle = fs.col
                    ctx.beginPath()
                    ctx.arc(sx + dx * fs.f, sy + dy * fs.f, fs.r, 0, 2 * Math.PI)
                    ctx.fill()
                }

                // 5. Floating Dust Motes Illuminated by Sunbeams
                var motes = root._particles
                var mLimit = isBackdrop ? 28 : 14
                for (var m = 0; m < mLimit && m < motes.length; m++) {
                    var mp = motes[m]
                    var ma = 0.08 + 0.14 * Math.sin(t * 1.1 + mp.phase)
                    ctx.fillStyle = "rgba(255, 251, 235, " + ma.toFixed(3) + ")"
                    ctx.beginPath()
                    ctx.arc(mp.x * w, mp.y * h, 0.8 + mp.depth * 1.0, 0, 2 * Math.PI)
                    ctx.fill()
                }
            } else if (mode === "clear_night") {
                // 1. Deep Nocturnal Atmospheric Depth + Subtle Milky Way Dust Band
                var lx = w * 0.82
                var ly = h * (isBackdrop ? 0.16 : 0.28)
                var mwGrad = ctx.createLinearGradient(0, h, w, 0)
                mwGrad.addColorStop(0.0, "rgba(15, 23, 42, 0.0)")
                mwGrad.addColorStop(0.5, "rgba(99, 102, 241, 0.07)")
                mwGrad.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                ctx.fillStyle = mwGrad
                ctx.fillRect(0, 0, w, h)

                // 2. Realistic Soft Lunar Atmospheric Ice Halo & Glowing Moon Disc
                var lHalo = ctx.createRadialGradient(lx, ly, 0, lx, ly, Math.max(w, h) * 0.42)
                lHalo.addColorStop(0.0, "rgba(241, 245, 249, 0.36)")
                lHalo.addColorStop(0.12, "rgba(203, 213, 225, 0.16)")
                lHalo.addColorStop(0.35, "rgba(129, 140, 248, 0.05)")
                lHalo.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                ctx.fillStyle = lHalo
                ctx.beginPath()
                ctx.arc(lx, ly, Math.max(w, h) * 0.42, 0, 2 * Math.PI)
                ctx.fill()

                // 3. Scintillating Starfield with Real Color Temperatures
                var stars = root._stars
                for (var s = 0; s < stars.length; s++) {
                    var st = stars[s]
                    var sa = 0.22 + 0.65 * Math.pow(0.5 + 0.5 * Math.sin(t * 1.7 + st.phase), 2.0)
                    ctx.fillStyle = "rgba(" + st.rgb + ", " + sa.toFixed(3) + ")"
                    ctx.beginPath()
                    ctx.arc(st.x * w, st.y * h, st.size, 0, 2 * Math.PI)
                    ctx.fill()
                }
            } else if (mode === "cloudy") {
                // Soft Sunlight Peeking Through Cloud Breaks when Partly Cloudy
                if (root.isPartlyCloudy && root.isDay) {
                    var px = w * 0.78
                    var py = h * 0.24
                    var pg = ctx.createRadialGradient(px, py, 0, px, py, Math.max(w, h) * 0.44)
                    pg.addColorStop(0.0, "rgba(254, 240, 138, 0.26)")
                    pg.addColorStop(0.35, "rgba(251, 191, 36, 0.09)")
                    pg.addColorStop(1.0, "rgba(251, 191, 36, 0.0)")
                    ctx.fillStyle = pg
                    ctx.fillRect(0, 0, w, h)
                }

                // Multi-depth Volumetric Cumulus Cloud Clusters
                var cls = root._clouds
                for (var c = 0; c < cls.length; c++) {
                    drawVolumetricCloud(ctx, w, h, cls[c], false, 0, 0, 0)
                }
            } else if (mode === "rain" || mode === "thunder") {
                // 1. Stormy Overcast Cumulonimbus Depth & Sheet Flash Illumination
                if (mode === "thunder") {
                    var thClouds = root._clouds
                    for (var tc = 0; tc < thClouds.length; tc++) {
                        drawVolumetricCloud(ctx, w, h, thClouds[tc], true, root.secondaryFlash, root.flashCenterX, root.flashCenterY)
                    }
                    if (root.flashAlpha > 0.01) {
                        var flashGlow = ctx.createRadialGradient(root.flashCenterX * w, root.flashCenterY * h, 0, root.flashCenterX * w, root.flashCenterY * h, w * 0.85)
                        flashGlow.addColorStop(0.0, "rgba(224, 242, 254, " + (root.flashAlpha * 0.30).toFixed(3) + ")")
                        flashGlow.addColorStop(0.5, "rgba(167, 139, 250, " + (root.flashAlpha * 0.14).toFixed(3) + ")")
                        flashGlow.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                        ctx.fillStyle = flashGlow
                        ctx.fillRect(0, 0, w, h)
                    }
                } else {
                    // Rain atmospheric cloud overhang
                    var rOver = ctx.createLinearGradient(0, 0, 0, h * 0.55)
                    rOver.addColorStop(0.0, "rgba(15, 23, 42, 0.45)")
                    rOver.addColorStop(0.6, "rgba(30, 58, 95, 0.14)")
                    rOver.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                    ctx.fillStyle = rOver
                    ctx.fillRect(0, 0, w, h * 0.55)
                }

                // 2. Procedural Forked Natural Lightning (rendered BEHIND foreground rain)
                if (mode === "thunder" && root.flashAlpha > 0.05 && root.activeBolt.length > 1) {
                    ctx.save()
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"
                    ctx.strokeStyle = "rgba(196, 181, 253, " + (root.flashAlpha * 0.45).toFixed(3) + ")"
                    ctx.lineWidth = isBackdrop ? 7.0 : 4.8
                    drawBoltPath(ctx, root.activeBolt, w, h)
                    for (var b = 0; b < root.boltBranches.length; b++) {
                        ctx.lineWidth = 2.6
                        drawBoltPath(ctx, root.boltBranches[b], w, h)
                    }
                    ctx.strokeStyle = "rgba(240, 249, 255, " + (root.flashAlpha * 0.96).toFixed(3) + ")"
                    ctx.lineWidth = isBackdrop ? 1.8 : 1.2
                    drawBoltPath(ctx, root.activeBolt, w, h)
                    for (var b2 = 0; b2 < root.boltBranches.length; b2++) {
                        ctx.lineWidth = 0.8
                        drawBoltPath(ctx, root.boltBranches[b2], w, h)
                    }
                    ctx.restore()
                }

                // 3. Multi-Depth Motion-Blurred Natural Rain Streaks (tapered needles)
                var drops = root._particles
                var dCount = root.isDrizzle ? Math.floor(drops.length * 0.55) : drops.length
                for (var rIdx = 0; rIdx < dCount; rIdx++) {
                    var dr = drops[rIdx]
                    var rx = dr.x * w
                    var ry = dr.y * h
                    var len = (dr.layer === 2 ? 32 : (dr.layer === 1 ? 20 : 11)) * (root.isDrizzle ? 0.55 : (isBackdrop ? 1.25 : 0.85))
                    var slant = len * 0.19
                    var alphaTop = 0.0
                    var alphaTip = dr.layer === 2 ? 0.16 : (dr.layer === 1 ? 0.30 : 0.14)
                    var rGrad = ctx.createLinearGradient(rx, ry, rx - slant, ry + len)
                    rGrad.addColorStop(0.0, "rgba(186, 230, 253, 0.0)")
                    rGrad.addColorStop(0.7, "rgba(186, 230, 253, " + (alphaTip * 0.55).toFixed(3) + ")")
                    rGrad.addColorStop(1.0, "rgba(224, 242, 254, " + alphaTip.toFixed(3) + ")")
                    ctx.strokeStyle = rGrad
                    ctx.lineWidth = dr.layer === 2 ? 1.9 : (dr.layer === 1 ? 1.0 : 0.65)
                    ctx.beginPath()
                    ctx.moveTo(rx, ry)
                    ctx.lineTo(rx - slant, ry + len)
                    ctx.stroke()
                }

                // 4. Horizon Mist Spray & Subtle Surface Crown Splashes
                var sprayBase = ctx.createLinearGradient(0, h * 0.78, 0, h)
                sprayBase.addColorStop(0.0, "rgba(148, 163, 184, 0.0)")
                sprayBase.addColorStop(1.0, "rgba(148, 163, 184, 0.10)")
                ctx.fillStyle = sprayBase
                ctx.fillRect(0, h * 0.78, w, h * 0.22)

                var splashes = root._splashes
                for (var sp = 0; sp < splashes.length; sp++) {
                    var sObj = splashes[sp]
                    var sxPos = sObj.x * w
                    var syPos = sObj.y * h
                    var spread = sObj.t * (isBackdrop ? 14 : 9)
                    var rise = Math.sin(sObj.t * Math.PI) * (isBackdrop ? 8 : 5)
                    var sAlpha = (1.0 - sObj.t) * 0.35
                    ctx.fillStyle = "rgba(224, 242, 254, " + sAlpha.toFixed(3) + ")"
                    ctx.beginPath()
                    ctx.arc(sxPos - spread, syPos - rise, 0.9, 0, 2 * Math.PI)
                    ctx.arc(sxPos + spread * 0.85, syPos - rise * 0.9, 0.9, 0, 2 * Math.PI)
                    ctx.fill()
                }

                // 5. Realistic Optical Convex Glass Water Droplets & Wet Trickle Paths
                var gDrops = root._glassDrops
                for (var g = 0; g < gDrops.length; g++) {
                    var gd = gDrops[g]
                    var gx = gd.x * w
                    var gy = gd.y * h
                    if (gd.trickler) {
                        var trailH = gd.trailLen * h
                        var tGrad = ctx.createLinearGradient(gx, gy - trailH, gx, gy)
                        tGrad.addColorStop(0.0, "rgba(148, 192, 232, 0.0)")
                        tGrad.addColorStop(1.0, "rgba(195, 226, 250, 0.075)")
                        ctx.strokeStyle = tGrad
                        ctx.lineWidth = Math.max(0.65, gd.radius * 0.28)
                        ctx.beginPath()
                        ctx.moveTo(gx - Math.sin(gd.y * 28.0 + gd.wobblePhase) * 2.8, gy - trailH)
                        ctx.quadraticCurveTo(gx + Math.cos(gd.y * 20.0 + gd.wobblePhase) * 2.2, gy - trailH * 0.5, gx, gy)
                        ctx.stroke()
                    }
                    drawGlassDroplet(ctx, gx, gy, gd.radius, gd.bokeh, gd.mist, gd.opacityScale)
                }
            } else if (mode === "snow") {
                // Soft Wintry Atmospheric Haze & Corner Frost Crystallization
                var fHaze = ctx.createLinearGradient(0, 0, 0, h)
                fHaze.addColorStop(0.0, "rgba(186, 230, 253, 0.08)")
                fHaze.addColorStop(0.5, "rgba(148, 163, 184, 0.03)")
                fHaze.addColorStop(1.0, "rgba(226, 232, 240, 0.07)")
                ctx.fillStyle = fHaze
                ctx.fillRect(0, 0, w, h)

                if (isBackdrop) {
                    var frostCorn = ctx.createRadialGradient(0, 0, 0, 0, 0, w * 0.38)
                    frostCorn.addColorStop(0.0, "rgba(224, 242, 254, 0.16)")
                    frostCorn.addColorStop(1.0, "rgba(224, 242, 254, 0.0)")
                    ctx.fillStyle = frostCorn
                    ctx.fillRect(0, 0, w, h)
                }

                // Multi-depth Real Bokeh Snow (crisp distant grains + soft out-of-focus foreground flakes)
                var flakes = root._particles
                var fLimit = isBackdrop ? 78 : 38
                for (var f = 0; f < fLimit && f < flakes.length; f++) {
                    var fl = flakes[f]
                    var fx = fl.x * w
                    var fy = fl.y * h
                    var rad = (fl.layer === 2)
                        ? (isBackdrop ? 8.5 + fl.sizeSeed * 7.0 : 4.5 + fl.sizeSeed * 3.5)
                        : ((fl.layer === 1) ? (2.2 + fl.depth * 2.0) : (1.1 + fl.depth))
                    var peakOp = (fl.layer === 2) ? 0.22 : ((fl.layer === 1) ? 0.55 : 0.32)

                    var sGrad = ctx.createRadialGradient(fx, fy, 0, fx, fy, rad)
                    sGrad.addColorStop(0.0, "rgba(248, 250, 252, " + peakOp.toFixed(3) + ")")
                    sGrad.addColorStop(fl.layer === 2 ? 0.45 : 0.35, "rgba(224, 242, 254, " + (peakOp * 0.55).toFixed(3) + ")")
                    sGrad.addColorStop(1.0, "rgba(186, 230, 253, 0.0)")
                    ctx.fillStyle = sGrad
                    ctx.beginPath()
                    ctx.arc(fx, fy, rad, 0, 2 * Math.PI)
                    ctx.fill()
                }
            } else if (mode === "fog") {
                // Layered Soft Gaussian Mist Banks (no hard sine stripes!)
                var banks = root._mistBanks
                for (var bIdx = 0; bIdx < banks.length; bIdx++) {
                    var bObj = banks[bIdx]
                    var bx = bObj.x * w
                    var by = (bObj.y + Math.sin(t * 0.25 + bObj.phase) * 0.03) * h
                    var rx = bObj.rx * w
                    var ry = bObj.ry * h
                    var breath = bObj.alpha * (0.85 + 0.15 * Math.sin(t * 0.4 + bObj.phase))

                    ctx.save()
                    ctx.translate(bx, by)
                    ctx.scale(1.0, ry / Math.max(1, rx))
                    var mGrad = ctx.createRadialGradient(0, 0, 0, 0, 0, rx)
                    mGrad.addColorStop(0.0, "rgba(203, 213, 225, " + breath.toFixed(3) + ")")
                    mGrad.addColorStop(0.55, "rgba(148, 163, 184, " + (breath * 0.45).toFixed(3) + ")")
                    mGrad.addColorStop(1.0, "rgba(100, 116, 139, 0.0)")
                    ctx.fillStyle = mGrad
                    ctx.beginPath()
                    ctx.arc(0, 0, rx, 0, 2 * Math.PI)
                    ctx.fill()
                    ctx.restore()
                }
            }

            ctx.restore()
        }
    }
}
