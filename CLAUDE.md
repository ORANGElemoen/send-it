# Send It: notes for Claude

2D side-view climbing race extraction game, built in **Godot 4.8** with **GDScript**.
Solo vs AI rival climbers, free assets only, ~4-week hobby build (started 15 Dec 2026).
Design lives in `docs/pitch.md` and `docs/gdd.md`; read the GDD before adding systems.

## Roles
- Orange (owner) is creative director: decides what is fun, plays every build, cuts scope.
- Claude writes most code, docs and tests, and proposes ideas, but never decides "fun" alone.
  Every change should end with something Orange can play and judge.

## Project layout
- `scenes/main.tscn`: the week 1 test wall. Holds, ledges and loot are hand-placed instances,
  so routes are edited in the Godot editor (2D view), not in code.
- `scenes/*.tscn`: small reusable scenes (hold, ledge, loot cache, climber).
- `scripts/`: one script per node type. `climber.gd` is the core of the game.
- `tuning/tuning.gd` + `tuning.tres`: every feel number. New gameplay numbers go here as
  `@export_range` vars in a group, never as magic numbers in scripts. The F1 panel picks them
  up automatically.
- `tests/smoke_test.gd`: headless test. Run it after every gameplay change.
- `scripts/game.gd` (autoload `Game`): input actions are registered in code, not project settings.

## Conventions
- Godot 4 GDScript, static typing everywhere (`var x: int`, `:=`, typed returns), tabs.
- Placeholder art is drawn in code with `_draw()` (flat shapes, small palette). Swap for free
  assets (Kenney, OpenGameArt, freesound) later; keep every asset's licence in `CREDITS.md`.
- Units: 40 px = 1 metre (`Game.PX_PER_METRE`). y goes down; the wall climbs to negative y.
- Keep scenes text-friendly: build small helper nodes in code rather than giant .tscn files.
- Prefer signals from the climber to the main scene over the climber knowing about UI.

## Commands
```
godot --headless --import --path .                          # first run / after adding files
godot --headless --path . --script res://tests/smoke_test.gd  # must print SMOKE TEST PASSED
godot --path .                                              # play
```

## Workflow
- Branch per feature, small PRs, Orange reviews and merges. Never push to `main` directly.
- When a mechanic changes, update `docs/gdd.md` in the same PR.
- After a change Orange will play, say exactly what to try and what to look for.
