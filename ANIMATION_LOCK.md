# ANIMATION LOCK — Do Not Touch

> [!CAUTION]
> **FROZEN FILES. READ-ONLY.** The animation files and regions listed in this
> document are hand-tuned and owned by the user. An AI agent MUST NOT edit,
> reformat, regenerate, replace, "fix", "improve", "modernize", or restore them
> unless the user explicitly names the file/animation **and** asks for an
> animation change in that same instruction.
>
> If a task appears to require touching a protected file, **stop and ask the
> user**. Do not guess, and do not bundle an animation change with other work.

This file overrides any general habit of cleaning up, refactoring, or rewriting
QML. "It still works" is not permission to change it.

---

## 0. The one-line rule

**Never modify an animation file or an animation region just because you are
already editing that directory, file, or component.**

The animations were broken repeatedly by well-intentioned rewrites (including a
full rollback to an old "Hyprconf Express" train implementation). That must not
happen again.

---

## 1. Scope

Two user-owned animation systems live in this project, plus a standalone demo
that shares one of them:

| System | Where | Behaviour |
| --- | --- | --- |
| **A. Dynamic Island perimeter travel** | `quickshell/island/` | Docked pill stretches to the corner, squeezes into a ball, bounces off the bezel, stretches into a hanging drip, free-falls, impact-squashes, hops, squashes again, holds 0.3 s, glides home, jelly-wobbles into the resting pill. Ghost-echo motion smear follows the body. |
| **B. Top-bar trail / capsule animation** | `quickshell/bar/` | Animated "wings" (`BarTrailBridge`) between the bar capsules (matrix / thunder themes) and the spring hover/press scale of capsule pills (`Pill`). |
| **C. Perimeter island demo** | `quickshell/island-train/` + `quickshell/components/` | Standalone water-drop perimeter demo sharing the same choreography language. |

Everything else (dock, launcher, lockscreen, settings, widgets, wallpaper FX)
has its own rules in `AGENTS.md`; this document covers the bar/island
animations above.

---

## 2. Tier 1 — Whole files are frozen

These files must stay **byte-identical**. No edits, no reordering, no
whitespace/comment changes, no autoformatters, no "small cleanups".

| # | File | Role | SHA-256 |
| --- | --- | --- | --- |
| 1 | `quickshell/island/IslandTravel.qml` | Water-drop choreography + velocity trail sampler | `fb94eeaae1d720f617bcad131d9e906b65f621e4bfc38870ebe7b913010422fe` |
| 2 | `quickshell/island/IslandShape.qml` | Glass silhouette + ghost-echo motion blur | `4a35358a2fbefac5c06f40449db463873f426b381331448b9fd310d1614a655a` |
| 3 | `quickshell/bar/BarTrailBridge.qml` | Animated matrix / thunder trail wings | `3b74957cd68fceae9652073ec7d4845d8c3893e8a3c2babd6d7d2141f7cc40e4` |
| 4 | `quickshell/bar/Pill.qml` | Capsule pill spring (OutBack overshoot 1.30) | `40c425934546340e76302a92038df8954668d5d3aae1f3a09dba29a6e92e4216` |
| 5 | `quickshell/components/IslandPerimeterAnimation.qml` | Six-phase perimeter timeline (demo) | `c58a59c4f15ae6ca5b7f3da5ab3f507ed09a7fbabc3808e08a05595e9587f6a9` |
| 6 | `quickshell/components/DynamicIsland.qml` | Droplet body used by the demo | `66f4ef802c8e6d3cd6da8bed709348dfad82e06299b1d4295d4cf8d6763b8dc6` |
| 7 | `quickshell/island-train/shell.qml` | Demo entry point / IPC | `a87cffa79d7f2c35c7b3dc1b89f058cd6aa8670bdc9c69316287d595526c138b` |
| 8 | `quickshell/island-train/qmldir` | Demo exports | `a8867dde3da9e74465d6912f7cddb2f9ac19f1f2bf9e317e8e29809effc7b267` |

Verify at any time:

```bash
cd ~/.hyprconf
sha256sum -c <<'EOF'
fb94eeaae1d720f617bcad131d9e906b65f621e4bfc38870ebe7b913010422fe  quickshell/island/IslandTravel.qml
4a35358a2fbefac5c06f40449db463873f426b381331448b9fd310d1614a655a  quickshell/island/IslandShape.qml
3b74957cd68fceae9652073ec7d4845d8c3893e8a3c2babd6d7d2141f7cc40e4  quickshell/bar/BarTrailBridge.qml
40c425934546340e76302a92038df8954668d5d3aae1f3a09dba29a6e92e4216  quickshell/bar/Pill.qml
c58a59c4f15ae6ca5b7f3da5ab3f507ed09a7fbabc3808e08a05595e9587f6a9  quickshell/components/IslandPerimeterAnimation.qml
66f4ef802c8e6d3cd6da8bed709348dfad82e06299b1d4295d4cf8d6763b8dc6  quickshell/components/DynamicIsland.qml
a87cffa79d7f2c35c7b3dc1b89f058cd6aa8670bdc9c69316287d595526c138b  quickshell/island-train/shell.qml
a8867dde3da9e74465d6912f7cddb2f9ac19f1f2bf9e317e8e29809effc7b267  quickshell/island-train/qmldir
EOF
```

Any mismatch means an animation file was altered. Restore it (§8) before doing
anything else, and report what changed.

---

## 3. Tier 2 — Frozen regions inside shared files

`shell.qml`, `Bar.qml` and the `qmldir` files are shared with feature work, so
they are **not** fully frozen. The regions below are. Line numbers move; use the
anchor text, never "the block around line N".

### 3.1 `quickshell/island/shell.qml` — six protected regions

1. **State flag** — `property bool isTrainRunning: false` must exist.
   The old train state must never come back:

   ```bash
   grep -nE "trainX|trainY|trainRotation|trainSpeed|trainDirection|trainPhase" quickshell/island/shell.qml   # must print nothing
   ```

2. **Travel controller + signals** — exactly one instance and its connections:

   ```qml
   IslandTravel { id: travel }

   Connections {
       target: travel
       function onSettled(destinationBottom) { ... }
       function onFinished(destinationBottom) { ... }
   }
   ```

   `onSettled` commits `activeIslandPosition` / `islandPosition`; `onFinished`
   clears `isTrainRunning`. Do not rename `travel` or remove either handler.

3. **Position switch functions** — all four must exist and keep this shape:
   `setIslandPositionWithAnimation(newPos)`, `startTrainToBottom()`,
   `startTrainToTop()`, `beginWaterDropTravel(destinationBottom)`.
   The IPC API (`setPosition`, `togglePosition`) must call
   `setIslandPositionWithAnimation`, **not** assign positions directly and
   **not** start any other animation.
   `beginWaterDropTravel()` seeds `screenW`, `screenH`, `margin`, `baseWidth`,
   `baseHeight`, `restRadius`, then calls `travel.start(destinationBottom)`.

4. **Body geometry hand-off** — `shapeContainer` must bind:

   ```qml
   x: root.isTrainRunning ? travel.bodyX : Math.round((parent.width - width) / 2)
   y: root.isTrainRunning ? travel.bodyY : (…resting…)
   width: root.isTrainRunning ? travel.bodyWidth : (…resting…)
   height: root.isTrainRunning ? travel.bodyHeight : (…resting…)
   rotation: 0
   ```

   `rotation` must remain a literal `0` — the droplet never rotates.

5. **Glass + smear props** — the `backgroundShape` (`IslandShape`) must keep:

   ```qml
   travelling: root.isTrainRunning
   travelRadius: travel.bodyRadius
   trailX: root.isTrainRunning ? travel.trailX : 0
   trailY: root.isTrainRunning ? travel.trailY : 0
   trailStrength: root.isTrainRunning ? travel.trailStrength : 0
   ```

   and its `visible` block must begin with `if (root.isTrainRunning) return true`.
   The ghost echoes are what produce the motion smear — do not "simplify" them.

6. **Content fade** — `collapsedBar.opacity` must keep the travel branch:

   ```qml
   opacity: root.isTrainRunning
            ? travel.contentOpacity
            : Math.max(0.0, 1.0 - root.animProgress * 3.5)
   ```

   Content must fade out before the squeeze and back in only after the droplet
   has reformed. Do not let the label ride along inside the travelling ball.

### 3.2 `quickshell/island/qmldir` — required exports

Must contain, at minimum:

```
IslandShape 1.0 IslandShape.qml
IslandTravel 1.0 IslandTravel.qml
```

`hypr-colors.py` regenerates this file. If its template loses either line, the
island fails to load the controller. **Fix the generator, not the exports.**

### 3.3 `quickshell/bar/Bar.qml` — protected regions

1. **Trail style state** (defaults and config parsing):

   ```qml
   property string capsuleStyle: "islands"        // "islands" | "glass"
   property string trailStyle: "matrix"           // "matrix" | "thunder" | "none"
   …
   if (cfg.capsule_style !== undefined) bar.capsuleStyle = cfg.capsule_style
   if (cfg.trail_style !== undefined) bar.trailStyle = cfg.trail_style
   ```

   Do not rename, re-type, or re-default these; do not add a fourth trail theme.

2. **Animated trail bridges** — both blocks, verbatim (margins `8`, `reverse`
   `false`/`true`, `theme: bar.trailStyle`, same `visible` condition):

   ```qml
   // ── ANIMATED TRAIL BRIDGES (Connecting Wings) ───────────────
   BarTrailBridge {
       id: leftBridge
       anchors.left: startIsland.right
       anchors.leftMargin: 8
       anchors.right: centerIsland.left
       anchors.rightMargin: 8
       anchors.verticalCenter: parent.verticalCenter
       reverse: false
       theme: bar.trailStyle
       visible: (bar.capsuleStyle === "islands") && (bar.trailStyle !== "none")
   }

   BarTrailBridge {
       id: rightBridge
       …
       reverse: true
       …
   }
   ```

   Do not move the bridges, change the margins, or gate them behind a new flag.

### 3.4 `quickshell/bar/qmldir` — required exports

Must contain `BarTrailBridge 1.0 BarTrailBridge.qml` and `Pill 1.0 Pill.qml`.

---

## 4. Tuning invariants (do not "fix" these values)

These are intentional, not accidents. Every duration/factor below was chosen and
approved by the user.

### 4.1 Pacing (`IslandTravel.qml`, milliseconds)

| Phase | Duration |
| --- | --- |
| `fadeOutDuration` | 90 |
| `reachCornerDuration` | 200 |
| `squeezeDuration` | 170 |
| `departureImpactDuration` | 90 |
| `departureReboundDuration` | 220 |
| `stretchDuration` | 150 |
| `fallDuration` | 380 |
| `impactDuration` | 100 |
| `hopDuration` | 140 |
| `dropBackDuration` | 130 |
| `settleBounceDuration` | 190 |
| `stretchHoldDuration` | **300** (the pause before the glide) |
| `glideDuration` | 360 |
| `reformWobbleDuration` | 170 |
| `reformSettleDuration` | 230 |
| `fadeInDuration` | 100 |

### 4.2 Proportions

`stretchFactor` 1.35 · `thicknessFactor` 0.8 · `ballFactor` 1.7 ·
`dropWidthFactor` 0.9 · `dropLengthFactor` 4.2 · `fallStretchFactor` 1.25 ·
`splashWidth/HeightFactor` 1.28 / 0.86 · `departureImpact*` 1.3 / 0.78 ·
`arrivalImpact*` 1.42 / 0.7 · `hopFactor` **0.4** · `contact*` 1.34 / 0.76 ·
`reformWide*` 1.09 / 0.8 · `reformTall*` 0.965 / 1.15 · `trailMaxLength` 34.

### 4.3 Structural rules

- **No rotation.** Deformation is expressed only through width / height /
  radius. Never reintroduce `trainRotation` or corner banking.
- **Welded edges.** Every paired `x`/`width` and `y`/`height` animation must
  keep identical easing and duration, so the bezel weld and centring hold on
  intermediate frames too.
- **Two impacts.** Departure corner bounce **and** arrival surface squash, with
  a real hop between the arrival impact and the second (smaller) squash.
- **Hold, then glide.** The droplet stays on the arrival surface for 300 ms
  before sliding home.
- **Rebound, not snap.** Final reform goes wide/flat → narrow/tall → exact rest
  pill. Do not replace it with a single linear scale.
- **No post-arrival motion.** After settling there must be no shockwave, ripple,
  travelling wave or UV displacement. `msFade: 0` style hand-offs stay as-is.
- **Rest geometry** (1920×1080, `topMargin` 10): pill ≈ 553–557 × 32, radius
  ≈ 16, welded to the bezel.

---

## 5. Hard-forbidden edits (each one already caused a regression)

Never do any of these, even if the code "looks simpler":

- ❌ Replacing `IslandTravel` with the old **Hyprconf Express** perimeter train
  (`trainX`, `trainY`, `trainSpeed`, `trainDirection`, `trainPhase`, 90° corner
  banks, neon speed trail, particle sparks).
- ❌ Adding rotation, `transformOrigin` tricks, or path following to the body.
- ❌ Changing any duration, factor, easing, or `overshoot` listed in §4.
- ❌ Removing the departure bounce, the second squash, the hop, or the 300 ms
  hold.
- ❌ Removing the `IslandShape` ghost echoes or capping them to one copy.
- ❌ Copying `shell.qml.bak` over `shell.qml`, restoring a whole
  `.backup_hyprconf-*` snapshot, or copying any `quickshell/island/shell.qml`
  from a backup without re-merging the current features.
- ❌ Regenerating `qmldir` without the `IslandTravel 1.0` / `IslandShape 1.0`
  exports, or without `BarTrailBridge 1.0` / `Pill 1.0` in the bar qmldir.
- ❌ Reformatting, re-indenting, alphabetizing, or running an autoformatter over
  any Tier 1 file.
- ❌ Swapping hand-written easing for `SpringAnimation` on the travel body
  "because the project prefers springs". The travel timeline is explicit.
- ❌ Deleting or renaming `travel`, `leftBridge`, `rightBridge`, `trailStyle`,
  `capsuleStyle`, or `isTrainRunning`.

---

## 6. What you may edit

Allowed without asking:

- Content, views, settings, scripts, documentation and business logic that are
  **outside** the regions in §3.
- Layout/styling of island or bar *content* as long as the travel/hand-off
  bindings and trail blocks stay intact.
- `Theme.qml` / `colors.json` colours (palette changes are not animation
  changes).
- New files that do not replace a Tier 1 file or shadow a Tier 2 export.

Not allowed without an explicit animation request:

- Any change that alters the motion, timing, shape, smear, bounce, hold or
  resting geometry of the island/bar.
- "Temporary" debug edits left in place.

If a feature genuinely requires an animation change, **ask first**, state the
exact file and property, and show the proposed before/after values.

---

## 7. Mandatory workflow after editing a shared file

Run from `~/.hyprconf`:

```bash
# 1. Tier 1 untouched?  (paste the full heredoc from §2)
sha256sum -c <<'EOF'
fb94eeaae1d720f617bcad131d9e906b65f621e4bfc38870ebe7b913010422fe  quickshell/island/IslandTravel.qml
4a35358a2fbefac5c06f40449db463873f426b381331448b9fd310d1614a655a  quickshell/island/IslandShape.qml
3b74957cd68fceae9652073ec7d4845d8c3893e8a3c2babd6d7d2141f7cc40e4  quickshell/bar/BarTrailBridge.qml
40c425934546340e76302a92038df8954668d5d3aae1f3a09dba29a6e92e4216  quickshell/bar/Pill.qml
c58a59c4f15ae6ca5b7f3da5ab3f507ed09a7fbabc3808e08a05595e9587f6a9  quickshell/components/IslandPerimeterAnimation.qml
66f4ef802c8e6d3cd6da8bed709348dfad82e06299b1d4295d4cf8d6763b8dc6  quickshell/components/DynamicIsland.qml
a87cffa79d7f2c35c7b3dc1b89f058cd6aa8670bdc9c69316287d595526c138b  quickshell/island-train/shell.qml
a8867dde3da9e74465d6912f7cddb2f9ac19f1f2bf9e317e8e29809effc7b267  quickshell/island-train/qmldir
EOF

# 2. Protected island anchors still present?
grep -n "IslandTravel" quickshell/island/qmldir
grep -n "id: travel\|function beginWaterDropTravel\|function startTrainToBottom" quickshell/island/shell.qml
grep -n "travel\.bodyX\|travel\.bodyY\|travel\.bodyWidth\|travel\.bodyHeight\|travel\.trail" quickshell/island/shell.qml
grep -nE "trainX|trainY|trainRotation|trainSpeed|trainDirection|trainPhase" quickshell/island/shell.qml || echo "no train state (good)"

# 3. Bar anchors still present?
grep -n "id: leftBridge\|id: rightBridge\|property string trailStyle" quickshell/bar/Bar.qml
grep -n "BarTrailBridge 1.0\|Pill 1.0" quickshell/bar/qmldir

# 4. Lint
qmllint quickshell/island/shell.qml quickshell/island/IslandTravel.qml quickshell/island/IslandShape.qml
```

Then restart the island and test **both directions**:

```bash
qs ipc -c island call island setPosition bottom   # full water-drop journey
qs ipc -c island call island setPosition top      # full journey back
```

Check the log for QML errors, and leave the island docked at the top.

---

## 8. If an animation was altered (restore procedure)

The trusted copy is `~/.backup-island-animations/` (outside the dotfiles tree so
config updates cannot wipe it):

```
~/.backup-island-animations/
├── README.txt
├── SHA256SUMS
└── quickshell/island/
    ├── shell.qml
    ├── IslandTravel.qml
    ├── IslandShape.qml
    └── qmldir
```

1. Restore the **animation-only** files first:

   ```bash
   cp -a ~/.backup-island-animations/quickshell/island/IslandTravel.qml \
         ~/.backup-island-animations/quickshell/island/IslandShape.qml \
         ~/.hyprconf/quickshell/island/
   ```

2. For `shell.qml`, **do not blindly copy**. Re-apply the six anchored regions
   from §3.1 into the current file so newer features survive.
3. Verify checksums, keep `qmldir` exports, `qmllint`, restart, test both
   directions, and leave the island at the top.

---

## 9. Known revert vectors (watch these)

- `quickshell/island/shell.qml.bak` — an old **Express train** copy. Restoring it
  reverts the whole animation. Never treat it as a source of truth; prefer
  deleting it when the user authorises.
- `~/.backup_hyprconf-shell-ninja/` — global snapshots that predate the
  water-drop work.
- `hypr-colors.py` — regenerates `qmldir`; its island template must keep the
  `IslandTravel 1.0` line.
- Config/update scripts that replace `quickshell/island/shell.qml` wholesale —
  after any update, re-check §3.1 before assuming the animation is intact.

---

## 10. Summary for the impatient AI

1. Read §2 and §3 before editing anything in `quickshell/island/` or
   `quickshell/bar/`.
2. If it is a Tier 1 file — **don't**.
3. If it is a Tier 2 region — **don't**.
4. Elsewhere in a shared file — edit freely, then run §7.
5. The animation is correct as it is. The user will tell you when it isn't.
