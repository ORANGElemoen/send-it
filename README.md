# Send It

A 2D climbing race extraction game. Loot the mountain, race rival climbers to the summit,
and top out before the storm hits. Every item you carry makes your grip drain faster.

Status: **week 1 prototype**, a single test wall to get climbing to feel good.

## Play it
1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. Open Godot, click **Import**, pick this folder's `project.godot`, then **Import & Edit**.
3. Press **F5** (or the play button top right).

## Controls
| Action | Keyboard | Gamepad |
|---|---|---|
| Reach for the next hold (hold to keep climbing) | Arrows / WASD | Left stick / D-pad |
| Dyno from a hold, jump from a ledge | Space | A |
| Catch a hold in the air | hold Space | hold A |
| Let go | X or Shift | B |
| Restart | R | Start |
| Tuning panel | F1 or Tab | Back |

## Holds
- Green **jug**: drains slowly. Stay still on it for a moment to shake out and recover grip.
- Yellow **edge**: normal.
- Red **crimp**: tiny, drains fast.
- Blue **sloper**: round, drains fairly fast.
- **Ledges** let you stand and recover fully.

## Tuning
Press F1 in game for live sliders on every feel number. "Save to tuning.tres" writes them
back to `tuning/tuning.tres` when you run from the editor. "Infinite grip" is handy for
testing route layouts (those runs don't count as a best time).

## Tests
```
godot --headless --path . --script res://tests/smoke_test.gd
```
