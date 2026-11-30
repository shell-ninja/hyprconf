# Perimeter Island

A self-contained Quickshell demo that sends a Dynamic Island around the monitor
perimeter — top-centre → top corner → side bezel → bottom corner → bottom-centre
— using water-drop squash-and-stretch instead of a plain slide.

## Run

```bash
quickshell -c island-train
```

Toggle by clicking the island, or over IPC:

```bash
qs ipc -c island-train call perimeterIsland togglePosition
qs ipc -c island-train call perimeterIsland setPosition bottom
qs ipc -c island-train call perimeterIsland state
```

`setCorner left|right` mirrors the journey to the other bezel. `quit` stops the
demo instance.

## Files

| Path | Role |
| --- | --- |
| `quickshell/island-train/shell.qml` | `ShellRoot` + full-screen click-through `PanelWindow`, input mask, IPC. |
| `quickshell/components/DynamicIsland.qml` | Droplet body, glass styling, content, resting placement, state. |
| `quickshell/components/IslandPerimeterAnimation.qml` | Deterministic six-phase `SequentialAnimation` timeline. |
| `quickshell/config/Config.qml` | Geometry, deformation factors, phase durations, `isBottom`, corner side. |

`island-train` imports the shared components through relative symlinks, matching
the project's existing multi-config convention. The entry point is intentionally
not `~/.config/quickshell/shell.qml`: Quickshell treats that path as the single
`default` config and stops discovering named configs (`island`, `bar`, …).

## Tuning

Everything derives from `Config.qml`:

- `baseWidth`, `baseHeight`, `cornerRadius`, `screenMargin`
- `stretchFactor` (1.35) and `thicknessFactor` (0.8)
- `squashWidthFactor` (0.85) and `squashHeightFactor` (1.15)
- `durationScale` — 1.0 gives ~1.68 s of motion and a ~1.78 s full lifecycle
- `travelRight` — right bezel by default, left when false
- `isBottom` — current docked position
