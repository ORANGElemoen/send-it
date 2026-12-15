# VERTEX (working title)

**Climb · Loot · Extract.** A stylized 3D rock-climbing extraction game set in a warm
sandstone canyon. Loot gear and valuables, climb dangerous routes, and send the extraction
route before rival climbers do.

Status: **prototype**. Walk around the canyon floor as an animated character, walk up to the
test wall, and climb it limb by limb.
Design: [`docs/gdd.md`](docs/gdd.md). Pitch: [`docs/pitch.md`](docs/pitch.md).

## Play it
1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. Open Godot, click **Import**, pick this folder's `project.godot`, then **Import & Edit**.
3. Press **F5** (or the play button top right). The mouse is captured; Esc frees it.

## Controls on the ground
| Action | Control |
|---|---|
| Move | WASD |
| Sprint / walk slowly | Shift / Ctrl |
| Jump / crouch | Space / C |
| Look around | Mouse |
| Start climbing (at the wall) | F or click |

## Controls on the wall (keyboard and mouse)
| Action | Control |
|---|---|
| Move the left hand | Hold **left mouse**, move the mouse, release over a hold |
| Move the right hand | Hold **right mouse**, move the mouse, release over a hold |
| Move the left foot | Hold **Q** (or Shift), move the mouse, release over a hold |
| Move the right foot | Hold **E** (or Space), move the mouse, release over a hold |
| Look around | Move the mouse with nothing held |
| Catch a hold while falling | Hold a hand button |
| Walk on a ledge | A / D |
| Step off the wall (standing on the ground) | F or S |
| Restart / tuning panel / free mouse | R / F1 / Esc |

While a limb is lifted, a disc shows its reach and a marker shows where it's going: green
means releasing will grab a hold, red means it won't.

## How climbing works
- Your body settles between the holds you're on. **Legs push you up**: to gain height, step
  your feet up, then reach higher with your hands.
- Each hand has its own **grip ring** (centre of the screen). A loaded hand drains; a free
  hand recovers. Feet on holds take weight off your hands. Standing on a ledge recovers both.
- If a hand runs out it slips. Lift your last hand with no feet on a ledge and you fall.
- Loot (orange boxes) is picked up by releasing a hand over it. It adds weight, and weight
  drains grip faster.

| Hold | Colour | Notes |
|---|---|---|
| Jug | Teal | Big, forgiving to grab, drains slowly |
| Edge | Pale grey | Normal |
| Crimp | Pink-red | Tiny: release precisely. Drains fast |
| Sloper | Purple | Round, drains fairly fast |
| Foot chip | Dark grey | Feet only |

## Tuning
Press F1 in game for live sliders on every feel number. "Save to tuning.tres" writes them
back to `tuning/tuning.tres` when you run from the editor. "Infinite grip" is handy for
testing routes (those runs don't count as a best time).

## Credits
Character and animations: Universal Animation Library by Quaternius (CC0). See `CREDITS.md`.

## Tests
```
godot --headless --path . --script res://tests/smoke_test.gd
```
