import QtQuick

// ═══════════════════════════════════════════════════════════════════════════
// ISLAND TRAVEL — real-time water-drop & viscous jelly physics controller
// ═══════════════════════════════════════════════════════════════════════════
// Continuous dt-integrated perimeter journey simulating a falling droplet
// and gelatinous impact:
//
//   docked pill ─► surface-tension coalesce at corner
//               ─► gravity-sagging pendant teardrop
//               ─► ballistic free-fall acceleration (teardrop elongation)
//               ─► floor/ceiling pancake splat #1 (volume-conserving squash)
//               ─► elastic vertical launch & parabolic bounce arc #1
//               ─► impact #2 ─► low skipping floor skate to center
//               ─► exponentially damped harmonic jelly jiggle ─► docked pill
//
// Owns bodyX/bodyY/bodyWidth/bodyHeight/bodyRadius/contentOpacity and smooth
// velocity trail telemetry so the host container's resting bindings remain intact.
Item {
    id: controller

    visible: false
    width: 0
    height: 0

    // ── Motion trail (velocity smear) ──────────────────────────────────────
    property real trailX: 0
    property real trailY: 0
    property real trailStrength: 0
    readonly property real trailMaxLength: 44
    property real _velX: 0
    property real _velY: 0
    property real _lastX: 0
    property real _lastY: 0

    // ── Runtime context, supplied by the host before start() ───────────────
    property real screenW: 0
    property real screenH: 0
    property real margin: 10
    property real baseWidth: 312
    property real baseHeight: 36
    property real restRadius: 18

    // ── Live body state, read by the host container ────────────────────────
    property bool running: false
    property bool targetBottom: false
    property real bodyX: 0
    property real bodyY: 0
    property real bodyWidth: 0
    property real bodyHeight: 0
    property real bodyRadius: 18
    property real contentOpacity: 1

    signal settled(bool destinationBottom)
    signal finished(bool destinationBottom)

    // ── Internal physics integrator state ──────────────────────────────────
    property string _stage: "idle"
    property real _stageTime: 0
    property real _vy: 0
    property real _vLaunch: 0
    property real _leadPos: 0
    property real _bw: 312
    property real _bh: 36
    property real _orbSize: 58
    property real _dripW: 30
    property real _dripH: 136
    property real _fallW: 26
    property real _fallH: 174
    property real _splat1W: 132
    property real _splat1H: 20
    property real _launchW: 40
    property real _launchH: 82
    property real _splat2W: 102
    property real _splat2H: 23
    property real _skipW: 56
    property real _skipH: 62

    // ── Math & coordinate helpers ──────────────────────────────────────────
    function clamp(v, lo, hi) {
        return Math.max(lo, Math.min(hi, v))
    }

    function lerp(a, b, t) {
        return a + (b - a) * t
    }

    function smoothstep(e0, e1, x) {
        const t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
        return t * t * (3.0 - 2.0 * t)
    }

    function easeInQuad(t) { return t * t }
    function easeOutQuad(t) { return 1.0 - (1.0 - t) * (1.0 - t) }
    function easeInOutQuad(t) { return t < 0.5 ? 2.0 * t * t : 1.0 - Math.pow(-2.0 * t + 2.0, 2) * 0.5 }
    function easeOutCubic(t) { return 1.0 - Math.pow(1.0 - t, 3) }
    function easeInOutCubic(t) { return t < 0.5 ? 4.0 * t * t * t : 1.0 - Math.pow(-2.0 * t + 2.0, 3) * 0.5 }

    function edgeX(w) {
        return controller.screenW - w - controller.margin
    }

    function centredX(w) {
        return (controller.screenW - w) / 2.0
    }

    function topFloor() {
        return controller.margin
    }

    function botFloor() {
        return controller.screenH - controller.margin
    }

    function anchoredY(h, onBottom) {
        return onBottom ? (botFloor() - h) : topFloor()
    }

    // ── Journey setup ──────────────────────────────────────────────────────
    function start(destinationBottom) {
        if (controller.running) return false
        if (controller.screenW <= 0 || controller.screenH <= 0) return false

        const bw = Math.max(1, controller.baseWidth)
        const bh = Math.max(1, controller.baseHeight)
        const orb = Math.max(46, Math.round(bh * 1.62))

        controller._bw = bw
        controller._bh = bh
        controller._orbSize = orb
        controller._dripW = Math.max(24, Math.round(orb * 0.52))
        controller._dripH = Math.max(orb * 2.15, Math.round(bh * 3.75))
        controller._fallW = Math.max(21, Math.round(orb * 0.45))
        controller._fallH = Math.round(controller._dripH * 1.28)
        controller._splat1W = Math.round(orb * 2.28)
        controller._splat1H = Math.max(16, Math.round(bh * 0.56))
        controller._launchW = Math.max(28, Math.round(orb * 0.69))
        controller._launchH = Math.round(orb * 1.42)
        controller._splat2W = Math.round(orb * 1.76)
        controller._splat2H = Math.max(19, Math.round(bh * 0.65))
        controller._skipW = Math.round(orb * 0.96)
        controller._skipH = Math.round(orb * 1.07)

        controller.targetBottom = destinationBottom

        // Seed exact starting geometry (pixel-identical handoff)
        controller.bodyWidth = bw
        controller.bodyHeight = bh
        controller.bodyRadius = controller.restRadius
        controller.bodyX = controller.centredX(bw)
        controller.bodyY = controller.anchoredY(bh, !destinationBottom)
        controller.contentOpacity = 1

        controller._lastX = controller.bodyX
        controller._lastY = controller.bodyY
        controller._velX = 0
        controller._velY = 0
        controller.trailX = 0
        controller.trailY = 0
        controller.trailStrength = 0

        controller._vy = 0
        controller._vLaunch = 0
        controller._leadPos = 0
        controller._stage = "fadeOut"
        controller._stageTime = 0
        controller.running = true
        return true
    }

    function stop() {
        controller.running = false
        controller._stage = "idle"
        controller.contentOpacity = 1
        controller.trailX = 0
        controller.trailY = 0
        controller.trailStrength = 0
    }

    function complete() {
        if (!controller.running) return
        controller.contentOpacity = 1
        controller.running = false
        controller._stage = "idle"
        controller.trailX = 0
        controller.trailY = 0
        controller.trailStrength = 0
        controller.finished(controller.targetBottom)
    }

    function advancePhysics(subDt) {
        const bw = controller._bw
        const bh = controller._bh
        const orb = controller._orbSize
        const toBottom = controller.targetBottom
        const dir = toBottom ? 1.0 : -1.0
        const rightEdge = controller.screenW - controller.margin

        controller._stageTime += subDt

        if (controller._stage === "fadeOut") {
            const dur = 0.060
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            controller.contentOpacity = 1.0 - (u * u)
            const pre = clamp((u - 0.45) / 0.55, 0.0, 1.0)
            const w = bw * (1.0 - 0.03 * pre * pre)
            controller.bodyWidth = w
            controller.bodyHeight = bh
            controller.bodyX = controller.centredX(w)
            controller.bodyY = controller.anchoredY(bh, !toBottom)
            controller.bodyRadius = controller.restRadius
            if (u >= 1.0) {
                controller._stage = "coalesce"
                controller._stageTime = 0
            }
        } else if (controller._stage === "coalesce") {
            const dur = 0.195
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            const cx = controller.centredX(bw * 0.97)
            const rx = controller.lerp(cx + bw * 0.97, rightEdge, controller.easeOutCubic(Math.min(1.0, u * 1.24)))
            const cornerBump = Math.sin(clamp((u - 0.62) / 0.38, 0.0, 1.0) * Math.PI)
            const w = controller.lerp(bw * 0.97, orb, controller.easeInOutCubic(u)) + orb * 0.16 * cornerBump
            const h = controller.lerp(bh, orb, controller.easeInQuad(u)) - orb * 0.14 * cornerBump
            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = rx - w
            controller.bodyY = controller.anchoredY(h, !toBottom)
            controller.bodyRadius = Math.min(w, h) * 0.5
            if (u >= 1.0) {
                controller._stage = "pendant"
                controller._stageTime = 0
            }
        } else if (controller._stage === "pendant") {
            const dur = 0.145
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            const w = controller.lerp(orb, controller._dripW, controller.easeInOutCubic(u))
            const h = controller.lerp(orb, controller._dripH, u * u)
            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = controller.edgeX(w)
            controller.bodyY = controller.anchoredY(h, !toBottom)
            controller.bodyRadius = w * 0.5
            if (u >= 1.0) {
                controller._stage = "freeFall"
                controller._stageTime = 0
                controller._vy = dir * ((2.0 * (controller._dripH - orb)) / dur)
                controller._leadPos = toBottom ? (controller.bodyY + h) : controller.bodyY
            }
        } else if (controller._stage === "freeFall") {
            const gFall = 6600.0
            controller._vy += dir * gFall * subDt
            controller._leadPos += controller._vy * subDt

            const vf = clamp((Math.abs(controller._vy) - 900.0) / 2700.0, 0.0, 1.0)
            const w = controller.lerp(controller._dripW, controller._fallW, vf)
            const h = controller.lerp(controller._dripH, controller._fallH, vf)
            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = controller.edgeX(w)
            controller.bodyRadius = w * 0.5

            if (toBottom) {
                if (controller._leadPos >= controller.botFloor()) {
                    controller.bodyY = controller.botFloor() - h
                    controller._stage = "splat1"
                    controller._stageTime = 0
                } else {
                    controller.bodyY = controller._leadPos - h
                }
            } else {
                if (controller._leadPos <= controller.topFloor()) {
                    controller.bodyY = controller.topFloor()
                    controller._stage = "splat1"
                    controller._stageTime = 0
                } else {
                    controller.bodyY = controller._leadPos
                }
            }
        } else if (controller._stage === "splat1") {
            const dur = 0.135
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            let w = controller._fallW
            let h = controller._fallH
            if (u < 0.40) {
                const k = controller.easeOutQuad(u / 0.40)
                w = controller.lerp(controller._fallW, controller._splat1W, k)
                h = controller.lerp(controller._fallH, controller._splat1H, k)
            } else {
                const k = controller.easeInOutQuad((u - 0.40) / 0.60)
                w = controller.lerp(controller._splat1W, controller._launchW, k)
                h = controller.lerp(controller._splat1H, controller._launchH, k)
            }
            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = controller.edgeX(w)
            controller.bodyY = controller.anchoredY(h, toBottom)
            controller.bodyRadius = Math.min(w, h) * 0.48

            if (u >= 1.0) {
                const gBounce = 5400.0
                const hopGap = clamp(controller.screenH * 0.068, 54.0, 92.0)
                controller._vLaunch = Math.sqrt(2.0 * gBounce * hopGap)
                controller._vy = -dir * controller._vLaunch
                controller._leadPos = toBottom ? controller.botFloor() : controller.topFloor()
                controller._stage = "bounce1"
                controller._stageTime = 0
            }
        } else if (controller._stage === "bounce1") {
            const gBounce = 5400.0
            controller._vy += dir * gBounce * subDt
            controller._leadPos += controller._vy * subDt

            const airP = clamp((dir * controller._vy + controller._vLaunch) / (2.0 * controller._vLaunch), 0.0, 1.0)
            const dev = (2.0 * airP) - 1.0
            const endW = airP < 0.5 ? controller._launchW : orb * 0.76
            const endH = airP < 0.5 ? controller._launchH : orb * 1.21
            const w = orb - (orb - endW) * (dev * dev)
            const h = orb + (endH - orb) * (dev * dev)

            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = controller.edgeX(w)
            controller.bodyRadius = Math.min(w, h) * 0.5

            if (toBottom) {
                if (controller._stageTime > 0.03 && controller._leadPos >= controller.botFloor()) {
                    controller.bodyY = controller.botFloor() - h
                    controller._stage = "splat2"
                    controller._stageTime = 0
                } else {
                    controller.bodyY = controller._leadPos - h
                }
            } else {
                if (controller._stageTime > 0.03 && controller._leadPos <= controller.topFloor()) {
                    controller.bodyY = controller.topFloor()
                    controller._stage = "splat2"
                    controller._stageTime = 0
                } else {
                    controller.bodyY = controller._leadPos
                }
            }
        } else if (controller._stage === "splat2") {
            const dur = 0.115
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            const startW = orb * 0.76
            const startH = orb * 1.21
            let w = startW
            let h = startH
            if (u < 0.42) {
                const k = controller.easeOutQuad(u / 0.42)
                w = controller.lerp(startW, controller._splat2W, k)
                h = controller.lerp(startH, controller._splat2H, k)
            } else {
                const k = controller.easeInOutQuad((u - 0.42) / 0.58)
                w = controller.lerp(controller._splat2W, controller._skipW, k)
                h = controller.lerp(controller._splat2H, controller._skipH, k)
            }
            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = controller.edgeX(w)
            controller.bodyY = controller.anchoredY(h, toBottom)
            controller.bodyRadius = Math.min(w, h) * 0.48

            if (u >= 1.0) {
                controller._stage = "skipGlide"
                controller._stageTime = 0
            }
        } else if (controller._stage === "skipGlide") {
            const dur = 0.28
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            const wobPeakW = bw * 1.10
            const wobPeakH = bh * 0.72

            const w = controller.lerp(controller._skipW, wobPeakW, controller.easeInOutCubic(u))
            let h = controller._skipH
            let skipGap = 0
            if (u < 0.58) {
                const s = u / 0.58
                skipGap = 24.0 * Math.sin(s * Math.PI)
                h = controller.lerp(controller._skipH, bh * 1.14, controller.easeInOutQuad(s))
            } else {
                const s = (u - 0.58) / 0.42
                skipGap = 0
                h = controller.lerp(bh * 1.14, wobPeakH, controller.easeInQuad(s))
            }

            const startCenterX = rightEdge - controller._skipW * 0.5
            const targetCenterX = controller.screenW * 0.5
            const cx = controller.lerp(startCenterX, targetCenterX, controller.easeInOutCubic(u))

            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = cx - w * 0.5
            controller.bodyY = toBottom
                ? (controller.botFloor() - h - skipGap)
                : (controller.topFloor() + skipGap)
            controller.bodyRadius = Math.min(w, h) * 0.5

            if (u >= 1.0) {
                controller._stage = "jellyWobble"
                controller._stageTime = 0
            }
        } else if (controller._stage === "jellyWobble") {
            const dur = 0.34
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            const tailFade = 1.0 - controller.smoothstep(0.76, 1.0, u)
            const osc = Math.exp(-4.0 * u) * Math.cos(u * Math.PI * 4.5) * tailFade

            const w = bw * (1.0 + 0.10 * osc)
            const h = bh * (1.0 - 0.28 * osc)
            controller.bodyWidth = w
            controller.bodyHeight = h
            controller.bodyX = controller.centredX(w)
            controller.bodyY = controller.anchoredY(h, toBottom)
            controller.bodyRadius = controller.lerp(h * 0.5, controller.restRadius, controller.smoothstep(0.82, 1.0, u))

            if (u >= 1.0) {
                controller.bodyWidth = bw
                controller.bodyHeight = bh
                controller.bodyX = controller.centredX(bw)
                controller.bodyY = controller.anchoredY(bh, toBottom)
                controller.bodyRadius = controller.restRadius
                controller.settled(toBottom)
                controller._stage = "fadeIn"
                controller._stageTime = 0
            }
        } else if (controller._stage === "fadeIn") {
            const dur = 0.085
            const u = clamp(controller._stageTime / dur, 0.0, 1.0)
            controller.contentOpacity = controller.easeOutCubic(u)
            if (u >= 1.0) {
                controller.complete()
            }
        }
    }

    // Samples velocity trail every compositor frame (delta-time normalized)
    function sampleTravel(dtSeconds) {
        const dt = (dtSeconds && dtSeconds > 0.0005 && dtSeconds < 0.08) ? dtSeconds : (1.0 / 60.0)
        const dx = controller.bodyX - controller._lastX
        const dy = controller.bodyY - controller._lastY
        controller._lastX = controller.bodyX
        controller._lastY = controller.bodyY

        const vx = dx / dt
        const vy = dy / dt
        const blend = 1.0 - Math.exp(-dt * 28.0)
        controller._velX = controller._velX + (vx - controller._velX) * blend
        controller._velY = controller._velY + (vy - controller._velY) * blend

        const mag = Math.sqrt(controller._velX * controller._velX
                              + controller._velY * controller._velY)

        if (mag < 25.0) {
            const decay = Math.exp(-dt * 18.0)
            controller.trailStrength *= decay
            if (controller.trailStrength < 0.01) {
                controller.trailStrength = 0
                controller.trailX = 0
                controller.trailY = 0
            }
            return
        }

        const len = Math.min(controller.trailMaxLength, mag * 0.017)
        controller.trailX = -controller._velX / mag * len
        controller.trailY = -controller._velY / mag * len
        const target = Math.min(1.0, mag / 1150.0)
        const sBlend = 1.0 - Math.exp(-dt * 24.0)
        controller.trailStrength = controller.trailStrength + (target - controller.trailStrength) * sBlend
    }

    FrameAnimation {
        running: controller.running
        onTriggered: {
            const dt = (frameTime && frameTime > 0.0005 && frameTime < 0.08) ? frameTime : (1.0 / 60.0)
            const steps = dt > 0.018 ? 2 : 1
            const subDt = dt / steps
            for (let i = 0; i < steps; i++) {
                if (controller.running) controller.advancePhysics(subDt)
            }
            if (controller.running) controller.sampleTravel(dt)
        }
    }
}
