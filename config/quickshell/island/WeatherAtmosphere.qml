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
    property real nextFlashAt: 1.8
    property var activeBolt: []
    property var boltBranches: []
    property var _particles: []
    property var _ripples: []
    property var _stars: []
    property var _glassDrops: []

    function seedScene() {
        var p = []
        var count = (root.mode === "backdrop") ? 72 : 34
        for (var i = 0; i < count; i++) {
            var s1 = ((i * 73 + 19) % 97) / 97.0
            var s2 = ((i * 41 + 53) % 89) / 89.0
            var s3 = ((i * 29 + 11) % 79) / 79.0
            p.push({
                x: s1,
                y: s2,
                depth: 0.35 + s3 * 0.65,
                phase: s2 * 6.28318,
                spin: (s1 - 0.5) * 1.8
            })
        }
        root._particles = p

        var rip = []
        var rCount = (root.mode === "backdrop") ? 12 : 7
        for (var r = 0; r < rCount; r++) {
            rip.push({
                x: ((r * 37 + 13) % 83) / 83.0,
                y: 0.72 + (((r * 19 + 7) % 23) / 23.0) * 0.24,
                t: (r / rCount)
            })
        }
        root._ripples = rip

        var st = []
        var stCount = (root.mode === "backdrop") ? 38 : 20
        for (var k = 0; k < stCount; k++) {
            st.push({
                x: ((k * 59 + 17) % 91) / 91.0,
                y: ((k * 31 + 11) % 71) / 95.0,
                phase: ((k * 17) % 31) * 0.2,
                size: 0.8 + (k % 3) * 0.55
            })
        }
        root._stars = st

        var gd = []
        var gdCount = (root.mode === "backdrop") ? 18 : 0
        for (var d = 0; d < gdCount; d++) {
            gd.push({
                x: ((d * 67 + 23) % 97) / 97.0,
                y: ((d * 43 + 19) % 89) / 89.0,
                speed: 0.04 + ((d % 5) * 0.015),
                radius: 2.2 + (d % 4) * 1.1,
                wobble: ((d * 13) % 19) * 0.3
            })
        }
        root._glassDrops = gd
    }

    function generateBolt() {
        var startX = 0.28 + Math.random() * 0.52
        var curX = startX
        var curY = 0.02
        var segs = []
        var branches = []
        segs.push({ x: curX, y: curY })

        var steps = 7
        for (var i = 1; i <= steps; i++) {
            curX += (Math.random() - 0.46) * 0.09
            curY = (i / steps) * (root.mode === "backdrop" ? 0.62 : 0.78)
            segs.push({ x: curX, y: curY })

            if (i >= 2 && i <= 5 && Math.random() > 0.38) {
                var bx = curX
                var by = curY
                var bSegs = [{ x: bx, y: by }]
                var dir = (Math.random() > 0.5) ? 1 : -1
                for (var j = 1; j <= 3; j++) {
                    bx += dir * (0.025 + Math.random() * 0.04)
                    by += 0.055 + Math.random() * 0.045
                    bSegs.push({ x: bx, y: by })
                }
                branches.push(bSegs)
            }
        }
        root.activeBolt = segs
        root.boltBranches = branches
        root.flashAlpha = 1.0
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
                var speedMul = (mode === "thunder") ? 1.45 : (root.isDrizzle ? 0.62 : 1.05)
                for (var i = 0; i < p.length; i++) {
                    var item = p[i]
                    item.y += dt * (0.85 + item.depth * 0.95) * speedMul
                    item.x -= dt * 0.19 * speedMul
                    if (item.y > 1.08) {
                        item.y = -0.10
                        item.x = ((item.x + 1.23) % 1.15)
                    }
                    if (item.x < -0.1) item.x += 1.15
                }
                var rip = root._ripples
                for (var r = 0; r < rip.length; r++) {
                    rip[r].t += dt * 1.15
                    if (rip[r].t >= 1.0) {
                        rip[r].t = 0.0
                        rip[r].x = ((rip[r].x * 1.73 + 0.31) % 0.92) + 0.04
                    }
                }
                var gd = root._glassDrops
                for (var g = 0; g < gd.length; g++) {
                    var drop = gd[g]
                    drop.y += dt * drop.speed
                    drop.x += Math.sin(root.simTime * 1.6 + drop.wobble) * dt * 0.004
                    if (drop.y > 1.06) {
                        drop.y = -0.05
                        drop.x = ((drop.x * 1.37 + 0.19) % 0.92) + 0.04
                    }
                }
            } else if (mode === "snow") {
                for (var s = 0; s < p.length; s++) {
                    var fl = p[s]
                    fl.y += dt * (0.09 + fl.depth * 0.14)
                    fl.x += Math.sin(root.simTime * 1.2 + fl.phase) * dt * 0.035
                    if (fl.y > 1.06) {
                        fl.y = -0.06
                        fl.x = ((fl.x + 0.37) % 1.0)
                    }
                }
            } else if (mode === "sunny") {
                for (var m = 0; m < p.length; m++) {
                    var mote = p[m]
                    mote.y -= dt * (0.04 + mote.depth * 0.05)
                    mote.x += Math.sin(root.simTime * 0.9 + mote.phase) * dt * 0.015
                    if (mote.y < -0.05) {
                        mote.y = 1.05
                    }
                }
            }

            if (mode === "thunder") {
                if (root.flashAlpha > 0.005) {
                    root.flashAlpha = Math.max(0.0, root.flashAlpha - dt * 3.4)
                }
                if (root.simTime >= root.nextFlashAt) {
                    root.generateBolt()
                    root.nextFlashAt = root.simTime + 2.4 + Math.random() * 2.8
                }
            } else {
                root.flashAlpha = 0.0
            }

            atmosCanvas.requestPaint()
        }
    }

    Canvas {
        id: atmosCanvas
        anchors.fill: parent

        function drawBoltPath(ctx, pts, w, h) {
            if (!pts || pts.length < 2) return
            ctx.beginPath()
            ctx.moveTo(pts[0].x * w, pts[0].y * h)
            for (var i = 1; i < pts.length; i++) {
                ctx.lineTo(pts[i].x * w, pts[i].y * h)
            }
            ctx.stroke()
        }

        function drawHexSnowflake(ctx, cx, cy, r, angle, alpha) {
            ctx.save()
            ctx.translate(cx, cy)
            ctx.rotate(angle)
            ctx.strokeStyle = "rgba(224, 242, 254, " + alpha.toFixed(3) + ")"
            ctx.lineWidth = 1.0
            for (var k = 0; k < 3; k++) {
                ctx.rotate(Math.PI / 3)
                ctx.beginPath()
                ctx.moveTo(-r, 0)
                ctx.lineTo(r, 0)
                ctx.stroke()
            }
            ctx.restore()
        }

        function drawCloudBank(ctx, w, h, offsetX, baseY, bankW, bankH, fillAlpha, rimAlpha) {
            ctx.save()
            var x0 = ((offsetX % (w + bankW * 1.4)) + (w + bankW * 1.4)) % (w + bankW * 1.4) - bankW * 1.2
            var grad = ctx.createLinearGradient(x0, baseY - bankH, x0, baseY + bankH * 0.4)
            grad.addColorStop(0.0, "rgba(148, 163, 184, " + fillAlpha.toFixed(3) + ")")
            grad.addColorStop(0.55, "rgba(51, 65, 85, " + (fillAlpha * 0.85).toFixed(3) + ")")
            grad.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")

            ctx.fillStyle = grad
            ctx.beginPath()
            ctx.moveTo(x0, baseY + bankH * 0.25)
            ctx.bezierCurveTo(x0 + bankW * 0.12, baseY - bankH * 0.45, x0 + bankW * 0.30, baseY - bankH * 0.65, x0 + bankW * 0.42, baseY - bankH * 0.42)
            ctx.bezierCurveTo(x0 + bankW * 0.52, baseY - bankH * 0.95, x0 + bankW * 0.76, baseY - bankH * 0.88, x0 + bankW * 0.84, baseY - bankH * 0.35)
            ctx.bezierCurveTo(x0 + bankW * 0.95, baseY - bankH * 0.30, x0 + bankW, baseY - bankH * 0.05, x0 + bankW, baseY + bankH * 0.25)
            ctx.closePath()
            ctx.fill()

            // Crisp specular top rim accent
            ctx.strokeStyle = "rgba(226, 232, 240, " + rimAlpha.toFixed(3) + ")"
            ctx.lineWidth = 1.0
            ctx.beginPath()
            ctx.moveTo(x0 + bankW * 0.08, baseY - bankH * 0.12)
            ctx.bezierCurveTo(x0 + bankW * 0.24, baseY - bankH * 0.58, x0 + bankW * 0.38, baseY - bankH * 0.50, x0 + bankW * 0.45, baseY - bankH * 0.44)
            ctx.bezierCurveTo(x0 + bankW * 0.55, baseY - bankH * 0.90, x0 + bankW * 0.74, baseY - bankH * 0.82, x0 + bankW * 0.85, baseY - bankH * 0.34)
            ctx.stroke()
            ctx.restore()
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
                // Smooth radial solar corona (no banded stepped rings)
                var sx = w * (isBackdrop ? 0.84 : 0.82)
                var sy = h * (isBackdrop ? 0.15 : 0.26)
                var maxR = Math.max(w, h) * (isBackdrop ? 0.48 : 0.62)

                var rad = ctx.createRadialGradient(sx, sy, 0, sx, sy, maxR)
                rad.addColorStop(0.0, "rgba(255, 251, 235, 0.38)")
                rad.addColorStop(0.14, "rgba(251, 191, 36, 0.22)")
                rad.addColorStop(0.40, "rgba(245, 158, 11, 0.08)")
                rad.addColorStop(1.0, "rgba(245, 158, 11, 0.0)")
                ctx.fillStyle = rad
                ctx.beginPath()
                ctx.arc(sx, sy, maxR, 0, 2 * Math.PI)
                ctx.fill()

                // Sweeping volumetric light beams
                ctx.save()
                ctx.translate(sx, sy)
                ctx.rotate(0.55 + Math.sin(t * 0.25) * 0.04)
                var beam = ctx.createLinearGradient(0, 0, -maxR * 1.15, maxR * 0.65)
                beam.addColorStop(0.0, "rgba(253, 230, 138, 0.10)")
                beam.addColorStop(0.55, "rgba(251, 191, 36, 0.03)")
                beam.addColorStop(1.0, "rgba(251, 191, 36, 0.0)")
                ctx.fillStyle = beam
                ctx.beginPath()
                ctx.moveTo(0, -18)
                ctx.lineTo(-maxR * 1.25, -90)
                ctx.lineTo(-maxR * 1.25, 140)
                ctx.lineTo(0, 26)
                ctx.closePath()
                ctx.fill()
                ctx.restore()

                // Futuristic counter-rotating orbital telemetry reticle rings
                var r1 = isBackdrop ? 74 : 42
                var r2 = isBackdrop ? 112 : 62
                ctx.save()
                ctx.translate(sx, sy)
                ctx.rotate(t * 0.18)
                ctx.strokeStyle = "rgba(251, 191, 36, 0.22)"
                ctx.lineWidth = 1.0
                ctx.setLineDash([8, 10])
                ctx.beginPath()
                ctx.arc(0, 0, r1, 0, 2 * Math.PI)
                ctx.stroke()

                ctx.rotate(-t * 0.32)
                ctx.strokeStyle = "rgba(253, 224, 71, 0.12)"
                ctx.setLineDash([3, 12])
                ctx.beginPath()
                ctx.arc(0, 0, r2, 0, 2 * Math.PI)
                ctx.stroke()
                ctx.restore()

                // Floating warm solar motes
                var motes = root._particles
                var mLimit = isBackdrop ? 32 : 16
                for (var m = 0; m < mLimit && m < motes.length; m++) {
                    var mp = motes[m]
                    var mx = mp.x * w
                    var my = mp.y * h
                    var ma = 0.16 + 0.14 * Math.sin(t * 1.4 + mp.phase)
                    ctx.fillStyle = "rgba(254, 243, 199, " + ma.toFixed(3) + ")"
                    ctx.beginPath()
                    ctx.arc(mx, my, 1.1 + mp.depth * 1.1, 0, 2 * Math.PI)
                    ctx.fill()
                }
            } else if (mode === "clear_night") {
                // Cool Lunar Halo & Orbital Ring
                var lx = w * 0.82
                var ly = h * (isBackdrop ? 0.16 : 0.26)
                var lr = Math.max(w, h) * 0.45
                var lGrad = ctx.createRadialGradient(lx, ly, 0, lx, ly, lr)
                lGrad.addColorStop(0.0, "rgba(226, 232, 240, 0.22)")
                lGrad.addColorStop(0.20, "rgba(129, 140, 248, 0.12)")
                lGrad.addColorStop(1.0, "rgba(129, 140, 248, 0.0)")
                ctx.fillStyle = lGrad
                ctx.beginPath()
                ctx.arc(lx, ly, lr, 0, 2 * Math.PI)
                ctx.fill()

                // Aurora sine ribbon across upper sky
                var aurGrad = ctx.createLinearGradient(0, 0, w, h * 0.45)
                aurGrad.addColorStop(0.0, "rgba(56, 189, 248, 0.04)")
                aurGrad.addColorStop(0.5, "rgba(129, 140, 248, 0.12)")
                aurGrad.addColorStop(1.0, "rgba(167, 139, 250, 0.03)")
                ctx.fillStyle = aurGrad
                ctx.beginPath()
                ctx.moveTo(0, h * 0.22)
                for (var ax = 0; ax <= w; ax += 24) {
                    var ay = h * 0.18 + Math.sin(ax * 0.012 + t * 0.45) * (isBackdrop ? 26 : 12)
                    ctx.lineTo(ax, ay)
                }
                ctx.lineTo(w, 0)
                ctx.lineTo(0, 0)
                ctx.closePath()
                ctx.fill()

                // Twinkling star sparkles
                var stars = root._stars
                for (var s = 0; s < stars.length; s++) {
                    var st = stars[s]
                    var sa = 0.20 + 0.55 * (0.5 + 0.5 * Math.sin(t * 2.1 + st.phase))
                    var sxPos = st.x * w
                    var syPos = st.y * h
                    ctx.fillStyle = "rgba(224, 231, 255, " + sa.toFixed(3) + ")"
                    ctx.beginPath()
                    ctx.arc(sxPos, syPos, st.size, 0, 2 * Math.PI)
                    ctx.fill()
                }
            } else if (mode === "cloudy") {
                if (root.isPartlyCloudy && root.isDay) {
                    var px = w * 0.80
                    var py = h * 0.24
                    var pg = ctx.createRadialGradient(px, py, 0, px, py, Math.max(w, h) * 0.38)
                    pg.addColorStop(0.0, "rgba(251, 191, 36, 0.20)")
                    pg.addColorStop(0.5, "rgba(251, 191, 36, 0.05)")
                    pg.addColorStop(1.0, "rgba(251, 191, 36, 0.0)")
                    ctx.fillStyle = pg
                    ctx.beginPath()
                    ctx.arc(px, py, Math.max(w, h) * 0.38, 0, 2 * Math.PI)
                    ctx.fill()
                }
                var scaleF = isBackdrop ? 1.0 : 0.45
                drawCloudBank(ctx, w, h, t * 9, h * 0.30, 320 * scaleF, 95 * scaleF, 0.16, 0.12)
                drawCloudBank(ctx, w, h, t * 14 + 140, h * 0.46, 380 * scaleF, 110 * scaleF, 0.20, 0.14)
                drawCloudBank(ctx, w, h, t * 7 + 280, h * 0.65, 290 * scaleF, 85 * scaleF, 0.14, 0.09)
                if (isBackdrop) {
                    drawCloudBank(ctx, w, h, t * 11 + 520, h * 0.22, 420, 125, 0.18, 0.12)
                }
            } else if (mode === "rain" || mode === "thunder") {
                // Cool storm sky upper gradient
                var stormTop = ctx.createLinearGradient(0, 0, 0, h * 0.65)
                stormTop.addColorStop(0.0, mode === "thunder" ? "rgba(139, 92, 246, 0.16)" : "rgba(56, 189, 248, 0.14)")
                stormTop.addColorStop(1.0, "rgba(15, 23, 42, 0.0)")
                ctx.fillStyle = stormTop
                ctx.fillRect(0, 0, w, h * 0.65)

                // Ambient thunder sky flash
                if (mode === "thunder" && root.flashAlpha > 0.01) {
                    ctx.fillStyle = "rgba(224, 242, 254, " + (root.flashAlpha * 0.18).toFixed(3) + ")"
                    ctx.fillRect(0, 0, w, h)
                }

                // Slanted Rain Streaks
                var drops = root._particles
                var dCount = root.isDrizzle ? Math.floor(drops.length * 0.55) : drops.length
                for (var rIdx = 0; rIdx < dCount; rIdx++) {
                    var dr = drops[rIdx]
                    var rx = dr.x * w
                    var ry = dr.y * h
                    var len = (root.isDrizzle ? 10 : 18) + dr.depth * (isBackdrop ? 22 : 12)
                    var slant = len * 0.24
                    var rAlpha = (root.isDrizzle ? 0.14 : 0.20) + dr.depth * 0.22
                    var rGrad = ctx.createLinearGradient(rx, ry, rx - slant, ry + len)
                    rGrad.addColorStop(0.0, "rgba(56, 189, 248, 0.0)")
                    rGrad.addColorStop(1.0, "rgba(125, 211, 252, " + rAlpha.toFixed(3) + ")")
                    ctx.strokeStyle = rGrad
                    ctx.lineWidth = root.isDrizzle ? 0.8 : (0.9 + dr.depth * 0.6)
                    ctx.beginPath()
                    ctx.moveTo(rx, ry)
                    ctx.lineTo(rx - slant, ry + len)
                    ctx.stroke()
                }

                // Horizon Sonar Splash Ripples
                var ripples = root._ripples
                for (var rp = 0; rp < ripples.length; rp++) {
                    var rObj = ripples[rp]
                    var rrx = rObj.x * w
                    var rry = rObj.y * h
                    var radX = 3 + rObj.t * (isBackdrop ? 26 : 16)
                    var radY = radX * 0.28
                    var rOp = (1.0 - rObj.t) * 0.32
                    ctx.save()
                    ctx.translate(rrx, rry)
                    ctx.scale(1.0, radY / radX)
                    ctx.strokeStyle = "rgba(56, 189, 248, " + rOp.toFixed(3) + ")"
                    ctx.lineWidth = 1.0
                    ctx.beginPath()
                    ctx.arc(0, 0, radX, 0, 2 * Math.PI)
                    ctx.stroke()
                    ctx.restore()
                }

                // Glass Window Refraction Droplets & Trickle Trails (Backdrop studio mode)
                if (isBackdrop) {
                    var gDrops = root._glassDrops
                    for (var g = 0; g < gDrops.length; g++) {
                        var gd = gDrops[g]
                        var gx = gd.x * w
                        var gy = gd.y * h
                        var tGrad = ctx.createLinearGradient(gx, gy - 36, gx, gy)
                        tGrad.addColorStop(0.0, "rgba(186, 230, 253, 0.0)")
                        tGrad.addColorStop(1.0, "rgba(186, 230, 253, 0.18)")
                        ctx.strokeStyle = tGrad
                        ctx.lineWidth = 1.2
                        ctx.beginPath()
                        ctx.moveTo(gx, gy - 36)
                        ctx.lineTo(gx, gy)
                        ctx.stroke()

                        ctx.fillStyle = "rgba(186, 230, 253, 0.24)"
                        ctx.beginPath()
                        ctx.arc(gx, gy, gd.radius, 0, 2 * Math.PI)
                        ctx.fill()
                        ctx.fillStyle = "rgba(255, 255, 255, 0.72)"
                        ctx.beginPath()
                        ctx.arc(gx - gd.radius * 0.3, gy - gd.radius * 0.3, gd.radius * 0.28, 0, 2 * Math.PI)
                        ctx.fill()
                    }
                }

                // Procedural Forked Plasma Lightning Bolt
                if (mode === "thunder" && root.flashAlpha > 0.05 && root.activeBolt.length > 1) {
                    ctx.save()
                    ctx.lineCap = "round"
                    ctx.lineJoin = "round"
                    // Outer plasma glow
                    ctx.strokeStyle = "rgba(167, 139, 250, " + (root.flashAlpha * 0.48).toFixed(3) + ")"
                    ctx.lineWidth = isBackdrop ? 6.5 : 4.5
                    drawBoltPath(ctx, root.activeBolt, w, h)
                    for (var b = 0; b < root.boltBranches.length; b++) {
                        ctx.lineWidth = 2.8
                        drawBoltPath(ctx, root.boltBranches[b], w, h)
                    }
                    // Razor white-cyan core
                    ctx.strokeStyle = "rgba(224, 242, 254, " + (root.flashAlpha * 0.95).toFixed(3) + ")"
                    ctx.lineWidth = isBackdrop ? 1.8 : 1.3
                    drawBoltPath(ctx, root.activeBolt, w, h)
                    for (var b2 = 0; b2 < root.boltBranches.length; b2++) {
                        ctx.lineWidth = 0.9
                        drawBoltPath(ctx, root.boltBranches[b2], w, h)
                    }
                    ctx.restore()
                }
            } else if (mode === "snow") {
                // Soft icy frost edge mist
                var frostTop = ctx.createLinearGradient(0, 0, 0, h * 0.5)
                frostTop.addColorStop(0.0, "rgba(186, 230, 253, 0.12)")
                frostTop.addColorStop(1.0, "rgba(186, 230, 253, 0.0)")
                ctx.fillStyle = frostTop
                ctx.fillRect(0, 0, w, h * 0.5)

                var flakes = root._particles
                var fLimit = isBackdrop ? 48 : 24
                for (var f = 0; f < fLimit && f < flakes.length; f++) {
                    var fl = flakes[f]
                    var fx = fl.x * w
                    var fy = fl.y * h
                    var fRad = 2.2 + fl.depth * (isBackdrop ? 4.2 : 2.6)
                    var fOp = 0.24 + fl.depth * 0.45
                    if (f % 3 === 0) {
                        drawHexSnowflake(ctx, fx, fy, fRad, t * fl.spin + fl.phase, fOp)
                    } else {
                        var sGrad = ctx.createRadialGradient(fx, fy, 0, fx, fy, fRad)
                        sGrad.addColorStop(0.0, "rgba(224, 242, 254, " + fOp.toFixed(3) + ")")
                        sGrad.addColorStop(1.0, "rgba(186, 230, 253, 0.0)")
                        ctx.fillStyle = sGrad
                        ctx.beginPath()
                        ctx.arc(fx, fy, fRad, 0, 2 * Math.PI)
                        ctx.fill()
                    }
                }
            } else if (mode === "fog") {
                // Layered Sinusoidal Volumetric Mist Ribbons
                for (var band = 0; band < 4; band++) {
                    var bandY = h * (0.24 + band * 0.20)
                    var amp = isBackdrop ? 22 : 10
                    var speed = (band % 2 === 0 ? 1 : -1) * (0.35 + band * 0.15)
                    var fGrad = ctx.createLinearGradient(0, bandY - 36, 0, bandY + 36)
                    fGrad.addColorStop(0.0, "rgba(148, 163, 184, 0.0)")
                    fGrad.addColorStop(0.5, "rgba(203, 213, 225, " + (0.07 + band * 0.025).toFixed(3) + ")")
                    fGrad.addColorStop(1.0, "rgba(148, 163, 184, 0.0)")

                    ctx.fillStyle = fGrad
                    ctx.beginPath()
                    ctx.moveTo(0, bandY - 36)
                    for (var x = 0; x <= w; x += 28) {
                        var dy = Math.sin(x * 0.015 + t * speed + band * 1.4) * amp
                        ctx.lineTo(x, bandY - 18 + dy)
                    }
                    for (var xr = w; xr >= 0; xr -= 28) {
                        var dy2 = Math.cos(xr * 0.012 - t * speed + band) * amp
                        ctx.lineTo(xr, bandY + 26 + dy2)
                    }
                    ctx.closePath()
                    ctx.fill()
                }
            }

            ctx.restore()
        }
    }
}
