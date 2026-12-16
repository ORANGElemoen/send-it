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
| 6 | Your belt | ramp down to the range | pressed a belt key or the wheel (slot 1 is always the ice axe; 2 and 3 use chalk and bandage) |
| 7 | Ice axe | training dummy | axe hit the dummy (left click or V) |
| 8 | Throw a rock | rocks to pick up on the range floor | a rock leaves your hand (F or G), hit or miss |
| 9 | Flare pistol | glowing flare pistol to pick up on the range | flare hit the dummy (hold right click to aim, left click to fire) |
| 10 | Your pack | anywhere | opened the inventory |
| 11 | Ride to Base Camp | Dusty's van | pressed E at the van |

- Keys on the card are read from the current bindings, so rebinding in Settings shows up on the
  next step.
- Walking ahead ticks off what you passed (over the log: steps 1-3; on the wall: 4; on top or
  down the ramp: 5), so nobody gets stuck.
- The card is a tip: turning tips off in Settings hides it (steps still tick along).
- **N** (`tutorial_next`) skips the current step; hold **Enter** (`skip_tutorial`, rebindable) for
  one second to skip straight to Base Camp. Both are printed on the card.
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

- Rocks and the flare pistol are not in your kit any more (combat controls rework): they are
  `WeaponPickup`s on the range floor (`ROCK_SPOTS`, `FLARE_PISTOL_SPOT` in the builder) that come
  back after 8 s (so a miss never leaves you stuck), added by `TutorialCombat` like the canyon's.
  The rocks have a warm light so they are easy to spot.
