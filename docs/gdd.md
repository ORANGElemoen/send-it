# Send It: game design doc

Living document. Update it in the same PR as any mechanic change.
Numbers here are starting points; the real values live in `tuning/tuning.tres`.

## Core loop (one run, 8 to 12 min)
1. **Base camp:** pick a route, pack a loadout under a weight limit. *(week 4)*
2. **Approach:** scramble to the wall, loot caches. *(week 2)*
3. **The climb:** hold to hold, manage grip, rest on ledges, place anchors. *(week 1-2)*
4. **Loot on the wall:** caches in risky spots off the line; weight drains grip faster. *(week 1-2)*
5. **Extract:** top out for full value and first-ascent bonus, or bail at a ledge and keep only
   the chest pouch. *(week 2-3)*
6. **Back at camp:** sell, buy gear, unlock harder routes. *(week 4)*

## Climbing (built in week 1)
- **Movement:** press a direction and the climber reaches for the best hold in a cone that way,
  within `max_reach` (150 px, 3.75 m). Score = distance x (1 + (1 - alignment) x `aim_angle_weight`),
  so straight-ahead holds win over closer side holds. Holding the direction keeps climbing.
  The targeted hold gets a white ring.
- **Reach:** takes `reach_time` scaled by distance (0.55x to 1x), costs `reach_cost` grip scaled
  the same way and by weight.
- **Grip:** 100 max. Hanging drains `hang_drain_per_sec` x hold multiplier x weight factor.

| Hold | Drain x | Notes |
|---|---|---|
| Jug (green) | 0.35 | Stay still `shake_out_delay` s to recover `jug_recover_per_sec` |
| Edge (yellow) | 1.0 | Default |
| Crimp (red) | 1.9 | Small; good for fast direct lines |
| Sloper (blue) | 1.4 | Will get slick in the storm (week 3) |

- **Pump:** below `pump_warning` (30%) the climber and grip icon shake and the bar turns red.
  At 0 you let go.
- **Ledges:** stand and recover `ledge_recover_per_sec`. One-way, so you climb up through them
  and drop onto them. Press down with no hold below to step off onto a ledge under you.
- **Dyno:** Space on a hold launches you (default up) for `dyno_cost` grip. Holding Space in the
  air catches the nearest hold within `catch_radius` once you rise slower than
  `catch_max_rise_speed` (the deadpoint). Catching costs `catch_cost` scaled by speed.
  Holding Space after letting go is a desperate catch.
- **Falls:** landing after more than `hard_landing_px` stuns you for `stun_time`.
  *(Week 2: anchors as checkpoints; a fall with no anchor below is death and loses the bag.)*
- **Weight:** each kg adds `weight_drain_per_kg` (4%) to every grip cost. A full 12 kg bag
  means +48% drain. The backpack sprite grows with weight.

## Test wall (week 1)
60 m tall (2,470 px). Two lines from the ground: a jug and edge line on the left (more moves,
easier) and a crimp and sloper line on the right (fewer moves, harsher). Ledges at 20 m (left)
and 41 m (right). A dyno shortcut near 27 m. Three loot caches on spurs off the main line:
energy bars (2 kg), lost camera (4 kg), old ice axe (6 kg). Top out at the flag. Best time is
saved locally. Done when: climbing it is fun with grey boxes.

## Pressure (week 3)
- **Storm front:** visible bar; on arrival holds get slick (slopers worst) and drain doubles.
- **AI rivals:** 2 or 3 climbers on parallel lines. Same rules as the player, simple line-following
  brain with a greed setting. They take caches and race for first ascent.
- **Sabotage (if time):** knock loose rocks down on climbers below.

## Open questions
- Does continuous hold-to-climb feel better than one press per move? (Tune `move_repeat_delay`.)
- Should rope and anchors be placed manually (skill) or automatically at ledges (simpler)?
- Chest-pouch size for bailing.
