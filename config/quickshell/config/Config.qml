pragma Singleton

import QtQuick

// Central configuration + runtime state for the perimeter-travelling island.
// Every dimension and duration is expressed relative to these tokens so the
// whole journey can be retimed from one place.
QtObject {
    id: config

    // ── Resting geometry ───────────────────────────────────────────────────
    property real baseWidth: 320
    property real baseHeight: 44
    property real cornerRadius: 22
    property real screenMargin: 10

    // ── Water-drop deformation ─────────────────────────────────────────────
    // Horizontal/vertical travel length and the narrow droplet thickness.
    property real stretchFactor: 1.35      // 1.35 × baseWidth
    property real thicknessFactor: 0.8     // 0.8 × baseHeight
    // Arrival impact: compress across the direction of travel, bulge along it.
    property real squashWidthFactor: 0.85
    property real squashHeightFactor: 1.15

    // ── Master pacing ──────────────────────────────────────────────────────
    // 1.0 → brisk fluid perimeter journey in ~1.42 s, full lifecycle in ~1.50 s.
    property real durationScale: 0.85

    readonly property int fadeOutDuration: Math.round(75 * durationScale)
    readonly property int phase1Duration: Math.round(165 * durationScale)
    readonly property int phase2Duration: Math.round(120 * durationScale)
    readonly property int phase3Duration: Math.round(380 * durationScale)
    readonly property int phase4Duration: Math.round(120 * durationScale)
    readonly property int phase5Duration: Math.round(165 * durationScale)
    readonly property int impactDuration: Math.round(95 * durationScale)
    readonly property int settleDuration: Math.round(320 * durationScale)
    readonly property int fadeInDuration: Math.round(85 * durationScale)

    // Fade-out → final settle. Content restoration is deliberately excluded.
    readonly property int travelDuration: fadeOutDuration
                                          + phase1Duration
                                          + phase2Duration
                                          + phase3Duration
                                          + phase4Duration
                                          + phase5Duration
                                          + impactDuration
                                          + settleDuration

    readonly property int lifecycleDuration: travelDuration + fadeInDuration

    // ── Runtime state ──────────────────────────────────────────────────────
    // false = docked top-centre, true = docked bottom-centre.
    property bool isBottom: false

    // true = travel around the right bezel, false = mirror to the left bezel.
    property bool travelRight: true
}
