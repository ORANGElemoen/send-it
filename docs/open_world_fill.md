# Filling the open world

Why: the 1 km map had big empty stretches (the ring of valley, the long ridge walls). Orange wanted
purposeful content, not clutter: new routes, caves you climb up to, cliffs to scale and search.
Plan image: `/mnt/project-files/open-world-fill/layout_plan.png` (15 sites).

## RockButte (`scripts/map/rock_butte.gd`, replaced CliffCave on 18 Dec)

Sculpted into the terrain heightfield (rounded, eroded edge, flat top), route by `TerrainFace`, caves cut into the cliff behind. The older notes below describe the first box-built version.
A raised cave or ledge camp set into a big cliff. A sandstone buttress (a `ClimbFace` with `build_rock`
and a pitch plan) rises from the ground to a shelf; behind the shelf is either
- **CAVE**: a doorway into a closed chamber (front, side, back walls and a roof) with two loot spots,
  a chest marker and a lantern, or
- **PERCH**: a rock back wall with two short wings, a bivouac tent, a chest, loot and a lantern.
Local space: origin at the foot of the route, +z out of the cliff. Exports: `kind`, `grade`, `height`
(the climb), `pitch_plan`, `loot_tier`, `shelf_depth`. The front of the cave wall is `shelf_depth` back,
or further if the route's top recedes (slab), so there is always ~5 m of standing room (`front_z()`).
Stepped wing blocks and boulders break up the silhouette. Only the foot is levelled (`terrain_pads`).

### Placing one
`tools/place_probe.gd` walks from a valley point into the ridge and prints the stage transform and the
`shelf_depth` at which the cliff has risen to the shelf height at the back. Run it on a tree WITHOUT the
stage already in it: the stage's own foot pad changes the ground it measures.

## Chests nobody walks to
`MapKit.container_spot(parent, pos, kind, tier)` marks a place for a chest/crate/pack. `CombatWorld`
puts a `LootContainer` there (meta `climb_only`) and `RivalBrain` skips those, so walking rivals don't
stand under a cliff. Climbing rivals (the waiting `RivalBot` at the route foot) are unchanged.

## Sites built (ridge)
Hollow Ledge (W, cave, g2, dyno), Eagle Perch (E, perch, g1), Wind Gallery (N, cave, g3, dyno+roof),
Sunstone Hollow (N, cave, g2, slab), Lizard Ledge (S, perch, g1), Kestrel Nest (S, cave, g3, slab+roof).
Tests: `tests/cliff_test.gd` (loot, solid shelf, closed chamber, chests) and
`tests/pitches_test.gd -- "<route name>"` (a bot tops each route). Screenshots: `tools/cliff_shots.gd`.

## Crag (replaced by free-standing RockButte towers on 18 Dec; notes below are the old box version)
A free-standing closed rock block (11 x 11 m) with a route up the front (`ClimbFace` with `build_rock`) to
a flat summit: flag, two loot spots and a climb-only chest marker. Stepped blocks and boulders at the foot.
Exports: `crag_name`, `grade`, `height`, `pitch_plan`, `loot_tier`. Placed on flat valley ground (check
with `tools/crag_probe.gd`), turned to face the mountain. Sites: Old Sentinel, Twin Fins, Weathered Tooth,
Hawk Stack, Chalk Needle, Broken Anvil. Test: `tests/crag_test.gd` (route, loot, solid summit, rock on every side).

## Mountain sites (RockButte on the cliff bands)
Ranger's Nook (Lower Shelf, perch), Terrace Hollow (Middle Terraces, cave), High Camp Cave and Skyline Perch
(High Camp). `tools/cliff_probe.gd` finds the foot of a level's cliff at an angle and the shelf depth.
If terrain pokes through the shelf (cliff_test "shelf is solid"), move the stage 1 to 2 m out from the cliff.
