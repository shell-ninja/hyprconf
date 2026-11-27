import QtQuick
import "."

// Continuous dt-integrated water-drop & viscous jelly physics timeline for island-train.
// Mirrors the full gravity fall, volume-conserving floor/ceiling splats, ballistic bounce,
// skipping floor skate, and damped harmonic jelly jiggle while honoring Config.travelRight
// and Config.durationScale.
Item {
    id: controller

    visible: false
    width: 0
    height: 0

    property Item island: null
    property bool running: false
    property bool targetBottom: false

    signal finished(bool destinationBottom)

    property string _stage: "idle"
    property real _stageTime: 0
    property real _vy: 0
    property real _vLaunch: 0
    property real _leadPos: 0
    property real _bw: 320
    property real _bh: 44
    property real _orbSize: 64
    property real _dripW: 33
    property real _dripH: 150
    property real _fallW: 28
    property real _fallH: 192
    property real _splat1W: 146
    property real _splat1H: 22
    property real _launchW: 44
    property real _launchH: 90
    property real _splat2W: 112
    property real _splat2H: 26
    property real _skipW: 62
    property real _skipH: 68

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }
    function lerp(a, b, t) { return a + (b - a) * t }
    function smoothstep(e0, e1, x) {
        const t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
        return t * t * (3.0 - 2.0 * t)
    }
    function easeOutQuad(t) { return 1.0 - (1.0 - t) * (1.0 - t) }
    function easeInQuad(t) { return t * t }
    function easeInOutQuad(t) { return t < 0.5 ? 2.0 * t * t : 1.0 - Math.pow(-2.0 * t + 2.0, 2) * 0.5 }
    function easeOutCubic(t) { return 1.0 - Math.pow(1.0 - t, 3) }
    function easeInOutCubic(t) { return t < 0.5 ? 4.0 * t * t * t : 1.0 - Math.pow(-2.0 * t + 2.0, 3) * 0.5 }

    function edgeX(w) {
        if (!island) return 0
        return Config.travelRight
            ? (island.screenWidth - w - Config.screenMargin)
            : Config.screenMargin
    }

    function anchoredEdgeOuterX() {
        return Config.travelRight
            ? (island.screenWidth - Config.screenMargin)
            : Config.screenMargin
    }

    function centredX(w) {
        if (!island) return 0
        return (island.screenWidth - w) / 2.0
    }

    function topFloor() { return Config.screenMargin }
    function botFloor() { return island ? (island.screenHeight - Config.screenMargin) : 0 }
    function anchoredY(h, onBottom) { return onBottom ? (botFloor() - h) : topFloor() }

    function start(destinationBottom) {
        if (!island || running) return false
        if (island.screenWidth <= 0 || island.screenHeight <= 0) return false

        const bw = Config.baseWidth
        const bh = Config.baseHeight
        const orb = Math.max(48, Math.round(bh * 1.48))

        controller._bw = bw
        controller._bh = bh
        controller._orbSize = orb
        controller._dripW = Math.max(26, Math.round(orb * 0.52))
        controller._dripH = Math.max(orb * 2.15, Math.round(bh * 3.45))
        controller._fallW = Math.max(22, Math.round(orb * 0.45))
        controller._fallH = Math.round(controller._dripH * 1.28)
        controller._splat1W = Math.round(orb * 2.28)
        controller._splat1H = Math.max(18, Math.round(bh * 0.52))
        controller._launchW = Math.max(30, Math.round(orb * 0.69))
        controller._launchH = Math.round(orb * 1.42)
        controller._splat2W = Math.round(orb * 1.76)
        controller._splat2H = Math.max(20, Math.round(bh * 0.62))
        controller._skipW = Math.round(orb * 0.96)
        controller._skipH = Math.round(orb * 1.07)

        targetBottom = destinationBottom
        island.contentOpacity = 1
        _vy = 0
        _vLaunch = 0
        _leadPos = 0
        _stage = "fadeOut"
        _stageTime = 0
        running = true
        return true
    }

    function stop() {
        running = false
        _stage = "idle"
        if (island) island.contentOpacity = 1
    }

    function complete() {
        if (!running) return
        running = false
        _stage = "idle"
        finished(targetBottom)
    }

    function advancePhysics(subDt) {
        if (!island) return
        const sc = Math.max(0.4, Config.durationScale)
        const bw = _bw
        const bh = _bh
        const orb = _orbSize
        const toBottom = targetBottom
        const dir = toBottom ? 1.0 : -1.0

        _stageTime += subDt

        if (_stage === "fadeOut") {
            const dur = 0.065 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            island.contentOpacity = 1.0 - (u * u)
            const pre = clamp((u - 0.45) / 0.55, 0.0, 1.0)
            const w = bw * (1.0 - 0.03 * pre * pre)
            island.width = w
            island.height = bh
            island.x = centredX(w)
            island.y = anchoredY(bh, !toBottom)
            island.radius = Config.cornerRadius
            if (u >= 1.0) { _stage = "coalesce"; _stageTime = 0 }
        } else if (_stage === "coalesce") {
            const dur = 0.21 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            const startW = bw * 0.97
            const startCenter = island.screenWidth * 0.5
            const cornerCenter = Config.travelRight
                ? (island.screenWidth - Config.screenMargin - orb * 0.5)
                : (Config.screenMargin + orb * 0.5)
            const cx = lerp(startCenter, cornerCenter, easeInOutCubic(u))
            const bump = Math.sin(clamp((u - 0.62) / 0.38, 0.0, 1.0) * Math.PI)
            const w = lerp(startW, orb, easeInOutCubic(u)) + orb * 0.16 * bump
            const h = lerp(bh, orb, easeInQuad(u)) - orb * 0.14 * bump
            // Keep outer corner edge clamped softly inside bezel
            let x = cx - w * 0.5
            if (Config.travelRight) x = Math.min(x, island.screenWidth - w - Config.screenMargin)
            else x = Math.max(x, Config.screenMargin)
            island.width = w
            island.height = h
            island.x = x
            island.y = anchoredY(h, !toBottom)
            island.radius = Math.min(w, h) * 0.5
            if (u >= 1.0) { _stage = "pendant"; _stageTime = 0 }
        } else if (_stage === "pendant") {
            const dur = 0.15 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            const w = lerp(orb, _dripW, easeInOutCubic(u))
            const h = lerp(orb, _dripH, u * u)
            island.width = w
            island.height = h
            island.x = edgeX(w)
            island.y = anchoredY(h, !toBottom)
            island.radius = w * 0.5
            if (u >= 1.0) {
                _stage = "freeFall"
                _stageTime = 0
                _vy = dir * ((2.0 * (_dripH - orb)) / dur)
                _leadPos = toBottom ? (island.y + h) : island.y
            }
        } else if (_stage === "freeFall") {
            const gFall = 6600.0 / (sc * sc)
            _vy += dir * gFall * subDt
            _leadPos += _vy * subDt

            const vf = clamp((Math.abs(_vy) - 900.0) / 2700.0, 0.0, 1.0)
            const w = lerp(_dripW, _fallW, vf)
            const h = lerp(_dripH, _fallH, vf)
            island.width = w
            island.height = h
            island.x = edgeX(w)
            island.radius = w * 0.5

            if (toBottom) {
                if (_leadPos >= botFloor()) {
                    island.y = botFloor() - h
                    _stage = "splat1"; _stageTime = 0
                } else {
                    island.y = _leadPos - h
                }
            } else {
                if (_leadPos <= topFloor()) {
                    island.y = topFloor()
                    _stage = "splat1"; _stageTime = 0
                } else {
                    island.y = _leadPos
                }
            }
        } else if (_stage === "splat1") {
            const dur = 0.14 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            let w = _fallW
            let h = _fallH
            if (u < 0.40) {
                const k = easeOutQuad(u / 0.40)
                w = lerp(_fallW, _splat1W, k)
                h = lerp(_fallH, _splat1H, k)
            } else {
                const k = easeInOutQuad((u - 0.40) / 0.60)
                w = lerp(_splat1W, _launchW, k)
                h = lerp(_splat1H, _launchH, k)
            }
            island.width = w
            island.height = h
            island.x = edgeX(w)
            island.y = anchoredY(h, toBottom)
            island.radius = Math.min(w, h) * 0.48
            if (u >= 1.0) {
                const gBounce = 5400.0 / (sc * sc)
                const hopGap = clamp(island.screenHeight * 0.068, 54.0, 92.0)
                _vLaunch = Math.sqrt(2.0 * gBounce * hopGap)
                _vy = -dir * _vLaunch
                _leadPos = toBottom ? botFloor() : topFloor()
                _stage = "bounce1"; _stageTime = 0
            }
        } else if (_stage === "bounce1") {
            const gBounce = 5400.0 / (sc * sc)
            _vy += dir * gBounce * subDt
            _leadPos += _vy * subDt

            const airP = clamp((dir * _vy + _vLaunch) / (2.0 * _vLaunch), 0.0, 1.0)
            const dev = (2.0 * airP) - 1.0
            const endW = airP < 0.5 ? _launchW : orb * 0.76
            const endH = airP < 0.5 ? _launchH : orb * 1.21
            const w = orb - (orb - endW) * (dev * dev)
            const h = orb + (endH - orb) * (dev * dev)

            island.width = w
            island.height = h
            island.x = edgeX(w)
            island.radius = Math.min(w, h) * 0.5

            if (toBottom) {
                if (_stageTime > 0.03 && _leadPos >= botFloor()) {
                    island.y = botFloor() - h
                    _stage = "splat2"; _stageTime = 0
                } else {
                    island.y = _leadPos - h
                }
            } else {
                if (_stageTime > 0.03 && _leadPos <= topFloor()) {
                    island.y = topFloor()
                    _stage = "splat2"; _stageTime = 0
                } else {
                    island.y = _leadPos
                }
            }
        } else if (_stage === "splat2") {
            const dur = 0.12 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            const startW = orb * 0.76
            const startH = orb * 1.21
            let w = startW
            let h = startH
            if (u < 0.42) {
                const k = easeOutQuad(u / 0.42)
                w = lerp(startW, _splat2W, k)
                h = lerp(startH, _splat2H, k)
            } else {
                const k = easeInOutQuad((u - 0.42) / 0.58)
                w = lerp(_splat2W, _skipW, k)
                h = lerp(_splat2H, _skipH, k)
            }
            island.width = w
            island.height = h
            island.x = edgeX(w)
            island.y = anchoredY(h, toBottom)
            island.radius = Math.min(w, h) * 0.48
            if (u >= 1.0) { _stage = "skipGlide"; _stageTime = 0 }
        } else if (_stage === "skipGlide") {
            const dur = 0.28 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            const wobPeakW = bw * 1.10
            const wobPeakH = bh * 0.72
            const w = lerp(_skipW, wobPeakW, easeInOutCubic(u))
            let h = _skipH
            let skipGap = 0
            if (u < 0.58) {
                const s = u / 0.58
                skipGap = 24.0 * Math.sin(s * Math.PI)
                h = lerp(_skipH, bh * 1.14, easeInOutQuad(s))
            } else {
                const s = (u - 0.58) / 0.42
                skipGap = 0
                h = lerp(bh * 1.14, wobPeakH, easeInQuad(s))
            }
            const startCenterX = Config.travelRight
                ? (island.screenWidth - Config.screenMargin - _skipW * 0.5)
                : (Config.screenMargin + _skipW * 0.5)
            const cx = lerp(startCenterX, island.screenWidth * 0.5, easeInOutCubic(u))

            island.width = w
            island.height = h
            island.x = cx - w * 0.5
            island.y = toBottom ? (botFloor() - h - skipGap) : (topFloor() + skipGap)
            island.radius = Math.min(w, h) * 0.5
            if (u >= 1.0) { _stage = "jellyWobble"; _stageTime = 0 }
        } else if (_stage === "jellyWobble") {
            const dur = 0.36 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            const tailFade = 1.0 - smoothstep(0.76, 1.0, u)
            const osc = Math.exp(-4.0 * u) * Math.cos(u * Math.PI * 4.5) * tailFade
            const w = bw * (1.0 + 0.10 * osc)
            const h = bh * (1.0 - 0.28 * osc)
            island.width = w
            island.height = h
            island.x = centredX(w)
            island.y = anchoredY(h, toBottom)
            island.radius = lerp(h * 0.5, Config.cornerRadius, smoothstep(0.82, 1.0, u))
            if (u >= 1.0) {
                island.width = bw
                island.height = bh
                island.x = centredX(bw)
                island.y = anchoredY(bh, toBottom)
                island.radius = Config.cornerRadius
                _stage = "fadeIn"; _stageTime = 0
            }
        } else if (_stage === "fadeIn") {
            const dur = 0.085 * sc
            const u = clamp(_stageTime / dur, 0.0, 1.0)
            island.contentOpacity = easeOutCubic(u)
            if (u >= 1.0) complete()
        }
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
        }
    }
}
