# VERTEX: combat design

Status: **Orange chose Option B** (15 Dec 2026). Labels as in `gdd.md`:
**[Brief]** from the concept brief, **[Suggestion]** Claude's proposal, **[Built]** in the prototype.

## What the brief asks for [Brief]
- Optional weapons in the loadout; ranged or close-range combat "in suitable areas".
- Ambushes at loot spots and route chokepoints, stealing from defeated players.
- Route interference and gear sabotage (cutting ropes) only if it stays fair.
- High-risk fights on exposed ledges where positioning matters.
- No cheap deaths, no spawn camping, no griefing that makes climbing unfun.
- Prototype is solo vs AI rivals first; multiplayer later.

## The one rule that makes it a climbing game [Suggestion]
**On the wall, you don't lose health, you lose grip.** Every hit on a climber drains grip
(and an ice axe shoves you along the wall). The gravity does the damage: a hit
is only deadly if it makes you fall, and that depends on how well you were climbing (feet on,
good holds, grip left, rope clipped). On the ground and on ledges you have normal health.

Why: it keeps combat and climbing one system instead of two, makes positioning and good
climbing your armour, and gives a fair counter to every attack (keep three points on,
rest on jugs, clip the rope, get out of the line of fire).

## Option A: Gear is the weapon (no guns)
Everything you fight with is climbing kit or the mountain itself.
- **Ice axe** (melee): on the ground a swing staggers and damages. On a wall you can
  strike a rival within reach: a big grip drain plus a shove along the wall.
- **Rocks** (thrown): pick up loose rock on ledges and the ground, throw in an arc. A hit on a
  climber drains grip and makes them flinch; on the ground it's light damage.
- **Rockfall**: loose blocks on routes that anyone above can kick loose onto climbers below.
- **Rope sabotage**: you can cut a rival's anchor, but it takes 3 seconds of standing next to
  it with a loud, visible effect, and it only removes their safety, it never drops them.
- Pros: most original, fits the brief's "climbing must not become griefing", cheap to build,
  AI rivals can use the same tools. Cons: less of the "extraction shooter" punch.

## Option B: Guns on the ground, gear on the wall (recommended)
Option A, plus a small set of guns that only work when both feet are planted.
- **Guns** (flare pistol, bolt rifle, slingshot as the starter): usable on the ground, ledges
  and summit platforms. While hanging on a wall you can't aim a gun: your hands are busy.
  Pick a stance on a ledge to shoot, and you're exposed while you do.
- **Shots on a climber** do grip damage, not health. A good climber with feet on
  survives a hit; a pumped climber on crimps may slip. Headshot or instant kill on a wall: never.
- **Wall tools** stay Option A (axe, rocks, rockfall, slow anchor cut).
- Shape of a fight: ambush at a loot ledge, a sniper on a spire covering a route, a race where
  the rival above drops rocks on you. Walls become the "safe but slow" lane, ledges the
  "strong but exposed" spots.
- Pros: keeps the extraction-shooter feel from the brief without breaking the climbing; clear
  places to fight. Cons: guns need aiming, hit feedback and AI cover behaviour, so it costs
  about a week more than A.

## Option C: Full shooter
Guns usable anywhere, one-handed pistols while hanging, normal health everywhere.
- Pros: familiar, punchy. Cons: climbing becomes a slow, helpless target state; the
  ambush-on-the-wall griefing the brief warns about becomes the best strategy; biggest build.

## Fairness rules (all options) [Suggestion]
1. No one-shot kills while climbing. Damage on the wall is grip damage only.
2. **Grace window:** after you land or catch a fall, 2 s where you can't be hit again.
3. **Hit cooldown:** after a hit, a climber can't be hit again for a moment (no stun-locking).
4. Sabotage is slow, loud and visible, and removes safety rather than killing.
5. Rivals can't start fights near the base of an extraction route (no camping the exit).
6. Loot from a defeated climber drops as a bag on the nearest ledge, so it's reachable.

## Solo vs AI rivals first [Suggestion]
- **Rival climbers** use the same climbing and combat rules. Behaviour: race for caches;
  if you're directly below them on the same route, drop a rock; if you're beside them, ice axe.
- **Ground bandit** (later, Option B only): holds a ledge near a cache, shoots at you on open
  ground, can't follow you up a wall.

## Recommendation
**Option B, built in two steps.** Step 1 is Option A's wall combat (grip damage, rocks, ice
axe, an AI rival who throws rocks down), because it tests whether fighting on a wall is fun at all.
Step 2 adds guns that only fire from a planted stance. Option A stays the fallback if the guns
don't feel good.

## Prototype [Built]
Combat is in the main world: press F5. (`scenes/combat_test.tscn` is now just the main scene.)
`scripts/combat/combat_world.gd` adds it all at runtime: your weapons, and a rival at the foot
of the start wall, the Practice Slab and the Red Spire. None at the Extraction Tower (rule 5).
- `combat.gd` (`Combat`): the rules. A hit on the wall drains grip; at 0 the climber slips off by
  itself. The axe also shoves a climber along the wall. A hit on the ground knocks you back,
  makes you stumble (`stagger_push`, `stagger_time`) and costs you health (`rock_health_damage` and friends). No hits while falling, for `fall_grace_sec`
  after a real fall, or within `hit_cooldown_sec` of the last hit.
- `player_combat.gd`: **left mouse uses whatever is in your hand** (set by hotbar keys 1-5):
  the **ice axe** swings; the **flare pistol** fires (only while you hold right click to aim).
  Empty hands do nothing, so left click never throws a rock. **F** (or G) throws a rock;
  **V** swings the axe from anywhere. All rebindable (Esc menu). On the wall, throwing or
  swinging costs `wall_attack_cost` grip, and the pistol doesn't work.
- **Ice axe, always yours**: it spawns in belt slot 1 (`Inventory.ensure_axe()`), can't be
  dropped, sold or moved off that slot, and survives losing your pack. It only shows in your
  hand (`axe_wielder.gd`, `ice_axe_model.gd`) while slot 1 is selected: nothing floats on your
  backpack any more. A swing plays the rig's `Sword_Attack` clip on the upper body
  (`action_layer.gd`); the blade lands ~0.23 s in (`axe_swing_speed`), on foot you turn and
  step in (`axe_lunge`), and only rivals within `axe_arc_deg` get hit. On the wall a miss bites
  the rock: sparks and a clink.
- **Rocks are pickups**: loose rocks lie at the foot of every wall (`weapon_pickup.gd`, spawned
  by `combat_world.gd`). Press E on one to put it in your pack (stacks to `rocks_max`); they come
  back after `rock_respawn_sec`. F throws one. On the ground you need a rock in your pack; on a
  wall you can always break one off the rock face.
- **Flare pistol is a pickup** (`flare_pistol_model.gd`): two lie near the start walls,
  glowing. The first gives you the pistol (placed on your belt) plus `flares_per_pistol`
  flares; every later pistol just adds flares (up to `gun_ammo`). Hold **right mouse** to aim:
  the camera zooms over your shoulder (`aim_zoom`, `aim_shoulder`), you can look up
  (`aim_max_pitch`), your character raises the pistol, and a crosshair appears. **Left click**
  fires along the crosshair (planted stance only, rivals within `gun_hit_radius` of the line).
- **Real guns** (`gun_db.gd`, models from the CC0 Quaternius Ultimate Gun Pack): a **pistol**
  (`pistol_1`: 30 grip a hit, 0.35 s between shots) and an **assault rifle** (`assaultrifle_1`:
  22 grip, hold left click to fire automatically, a degree of spread). Each uses its own ammo
  item (`pistol_ammo`, `rifle_ammo`) and is hitscan along the crosshair, with a camera kick,
  muzzle sparks, a tracer, synthesized shot sounds and the usual hit marker. They only work from
  a planted stance (ground, ledges): on the wall you still have the axe and rocks (option B).
  The flare pistol is the same system with flares as ammo.
- **Hit registration**: a bullet hits the climber whose body is nearest the crosshair line, where
  the body is a capsule from the knees to the top of the head (`gun_hit_radius`), so head, chest
  and legs all count. A head hit does `headshot_mult` times the damage (orange hit marker). Bullets
  have only their own fire rate: they do **not** use the per-target `hit_cooldown_sec` that slow
  hits (rocks, the axe) share. That cooldown used to swallow about two of every three shots.
  The fall and landing grace periods still protect a climber who just fell.
- **Gun feel**: muzzle flash (light, flame ball, sparks), the rig's own `Pistol_Shoot` clip kicks
  the arms, the camera jumps up and a hair sideways with each shot and settles back
  (`gun_kick`, `gun_recoil_recovery`), a fading tracer, dust, sparks, a ricochet whine and a
  bullet hole that fades on rock, and shots with a crack, a thump and a canyon echo (synthesized).
  No gun SFX/VFX packs on the Godot Asset Store are CC0/MIT and fit, so all of it is built in code.
- **Magazines and reloading**: every gun has a magazine you shoot from (pistol 12, rifle 30, flare
  gun 2: `*_mag_size`). The hotbar slot and a readout under the crosshair show **rounds in the
  mag / rounds in reserve** (e.g. 30 | 120). **R** (rebindable, "Reload") moves reserve rounds
  into the mag, taking `*_reload_sec` with the rig's reload clip, a mag-out and mag-in click and a
  bar under the crosshair; you can't fire meanwhile, and switching guns or climbing cancels it. An
  empty mag reloads by itself after `auto_reload_delay` (or when you pull the trigger); with no
  reserve left it just clicks. Ammo pickups add to the reserve (up to `*_ammo_max`). A new gun
  comes with a full mag. Restart-run moved to `/` so R is free.
- **Finding guns**: guns and ammo boxes lie at the foot of the lowest walls (a light beam marks
  them), pistols and rifles in turn (`combat_world.gd` `_scatter_pickups`). The first pistol or
  rifle brings `*_ammo_per_pickup` rounds, more pickups and ammo boxes add rounds up to
  `*_ammo_max`. They go on a free belt slot (the belt is 5 slots: axe, chalk, bandage, then guns),
  otherwise into the pack to drag across. Lose your pack and you lose them; the axe stays.
  Numbers: Combat group in `tuning.tres`. Aim up/down poses and reloads are not in yet (the rig
  has `Pistol_Aim_Up/Down` and `Pistol_Reload`), and the rifle uses the pistol aim pose.
- **No hit/miss text.** Your hits show a hit marker on the crosshair (X ticks, orange when it
  knocks a climber off) with a tick sound, and a floating damage number (grip lost) on the
  target. Misses are silent (the pick clinks on rock, a rock just flies).
- **Hit feel** (`combat_feel.gd`, `combat_sfx.gd`): a heavy hit freezes the game for
  `hit_stop_sec`, shakes the camera (`hit_shake`), flashes the target white, plays a flinch
  (`Hit_Chest`) on its upper body, throws sparks and pops up the damage number. Sounds (whoosh, thunk, clink, crunch, pop) are synthesized in
  code at startup, so there are no sound files to license.
- `rival_bot.gd` (`RivalBot`): no floating label any more (no floating text); steers a second `Player` + `Climber` (`is_bot`) through
  `debug_move`, so it climbs, rests and slips by your rules. It wakes when you come within
  `rival_wake_range`, races you up, warns "ROCK!" for `rival_warn_sec` before throwing at you
  below it, and goes back to the start when you leave.
- `thrown_rock.gd`: ballistic rock that hits the first climber it passes near and stops on rock.
- Characters are on physics layer 3 (value 4), so nobody climbs on anybody.
- All numbers are in the **Combat** and **Rival** groups of `tuning.tres` (F1 panel).
- Test: `godot --headless --path . --script res://tests/combat_test.gd`.

Not yet: health for rivals, rivals using the pistol or axe, loot drop on defeat, a held
model for the flare pistol.

## Bullets and staggered targets
A grounded target hit by a non-bullet is knocked up briefly; the "falling" protection used to
block every bullet during that hop, so shots landed about once a second. Bullets now ignore the
falling block and never launch grounded targets. Pistol and rifle hits cost health on the ground
(`pistol_health_damage`, `rifle_health_damage`); `hit_cooldown_sec` only applies to axe and rocks.

## Killing rivals
Rivals have `rival_health`. Bullets always cost health (grip drain x `rival_health_per_grip`); axe and
rocks cost health only on the ground (on a wall they drain grip); a long fall too. At zero the rival
vanishes (`Combat.set_dead` removes it from every hit test) and leaves a `RivalBag`: E opens it in the
inventory panel, hold E takes everything. It comes back at the foot of its route after `rival_respawn_sec`
once you are away.

## Holster (Z) and what's in your hands
Z puts everything away (no belt slot selected, empty hands; any 1-5 key brings something back).
It is a rebindable action `holster`. What you hold changes grip drain on the wall: empty hands 1.0,
ice axe `axe_hand_drain_mult` (0.85, a small bonus), a gun `gun_hand_drain_mult` (1.6). Climber reads it as
`hand_drain_mult`; PlayerCombat sets it whenever the hand item changes.
