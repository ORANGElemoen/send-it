# Getting Started (tutorial)

Where new players begin. Orange asked for it on 15 Dec 2026: a separate getting-started area
that explains moving and the controls with pop-ups, has a target dummy to shoot and throw rocks
at, and ends with a van to Base Camp.

## How it plays
A narrow sandstone gully, walked from the start (+z) towards the van (-z). No signs or floating
place names: the props show what each spot is for, and one card on the left says what to do.

| # | Step | Where | Done when |
|---|------|-------|-----------|
| 1 | Look around | start camp (tent, fire ring, crates) | walked 4 m |
| 2 | Sprint | gully | sprinted for 0.8 s |
| 3 | Jump the log | fallen log across the gully | jumped and landed past it |
| 4 | Grab the rock | 4.5 m practice wall, easy route "First Steps" | climbing |
| 5 | Climb to the top | same (grip ring explained) | standing on top |
| 6 | Your belt | ramp down to the range | changed what's in your hand (slot 1 is the axe) |
| 7 | Ice axe | training dummy | axe hit the dummy (left click) |
| 8 | Throw a rock | rocks by the table to pick up, line of stones to throw from (F) | rock hit the dummy |
| 9 | Flare pistol | pickup by the weapon rack; right mouse aim, left click | flare hit the dummy |
| 10 | Your pack | anywhere | opened the inventory |
| 11 | Ride to Base Camp | Dusty's van | pressed E at the van |

- Keys on the card are read from the current bindings, so rebinding in Settings shows up on the
  next step.
- Walking ahead ticks off what you passed (over the log: steps 1-3; on the wall: 4; on top or
  down the ramp: 5), so nobody gets stuck.
- The card is a tip: turning tips off in Settings hides it (steps still tick along).
- Hold Enter (`skip_tutorial`, rebindable) for one second to skip straight to Base Camp.
- No expedition starts here and there are no rivals, so nothing can cost you your pack.

## Code
- `scenes/getting_started.tscn`: Trailhead (builder), Ground, Dummy, Climber, Player,
  CameraRig, HUD, CombatWorld.
- `scripts/tutorial/trailhead_builder.gd`: builds the gully and props in code (`@tool`, so it
  shows in the editor). Station positions are constants at the top.
- `scripts/tutorial/getting_started.gd`: the steps, the van and the skip.
- `scripts/tutorial/tutorial_hud.gd`: extends `Hud` (grip ring, messages, prompt) with the card.
- `scripts/tutorial/target_dummy.gd`: the straw dummy (Quaternius Dummy.gltf) with a hidden
  Climber + Player stand-in, so `Combat` hits it exactly like a rival.
- `scripts/tutorial/tutorial_combat.gd`: `CombatWorld` without rivals, plus the dummy.
- `scripts/tutorial/tutorial_progress.gd` + `scripts/boot.gd`: `user://progress.cfg` remembers
  the tutorial is done; `scenes/boot.tscn` (main scene) picks the first scene.
- Test: `tests/tutorial_test.gd` plays it through and checks boot and skip.

- Replay it any time from Base Camp: Esc, then **Replay Tutorial**.

## Open
- Steps 6-9 follow the current combat controls (axe fixed in belt slot 1, rocks picked up and thrown
  with F, flare gun a pickup aimed with right mouse, left click uses what is in hand).
