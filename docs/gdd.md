# VERTEX: game design doc

Living document. Update it in the same PR as any mechanic change.
Built on Orange's *VERTEX Game Concept Brief*. Labels: **[Brief]** = established in the brief,
**[Suggestion]** = Claude's proposal for Orange to accept or reject, **[Built]** = in the prototype now.
Real values live in `tuning/tuning.tres`.

## 1. Concept [Brief]
Stylized 3D open-world PvPvE extraction game with a rock-climbing twist, in a vast warm canyon
wilderness (American Southwest / great gorge scale). Extraction is earned by physically
completing a climb. Rival climbers may race, ambush, rob or interfere.

**Strongest, most original parts** [Suggestion]: (1) "send the route to extract" turns
extraction into a skill test instead of walking to a zone; (2) loot weight feeding directly into
climbing difficulty makes greed physical; (3) exposure: fights and theft on a wall where
positioning and grip matter more than aim. The guns and open world are the least original parts
and the most expensive, so they come last.

## 2. Core loop [Brief]
1. **Prepare & deploy:** loadout of tools, supplies, optional weapons; decide what to risk.
2. **Explore & scavenge:** canyon paths, caves, camps, outposts, caches.
3. **Climb & navigate:** stamina, grip, gear durability, exposure; safe vs short vs lucrative routes.
4. **Encounter rivals:** avoid, cooperate, ambush, fight, steal, sabotage (kept fair).
5. **Send a route & extract:** finish an extraction climb to secure loot.
6. **Progress & redeploy:** better gear and options, cosmetics, harder expeditions.

## 3. Climbing [Built unless marked]
Orange found steering each hand and foot too difficult, so since 15 Dec 2026 you steer the body
and the limbs place themselves. (The old four-limb version is in git at `f39dd07`.)

- **No climb mode:** run into a wall for a moment (`climb_push_time`) or jump at it and you are
  climbing. Speed carries over. Any steep solid surface works, whatever way it faces, except
  bodies in the group `no_climb` (trees, the cliffs at the edge of the map).
- **Any mountain, any ledge [Built]:** the whole mountain is climbable, not only the holds routes.
  Any rock steeper than `walk_max_slope_deg` (45) can be climbed, from low slabs to overhangs; on
  bare rock your hands and feet smear and drain `rock_drain`, and routes with holds are still the
  cheap way (jugs rest you) and carry the best loot. Slabs cost less grip than vertical walls
  (`slab_drain_share`, rising to full at 90 degrees). Gentle ground never throws you off: climbing
  up or down onto anything walkable stands you up on it, and if you slide onto a slope too steep
  to walk (up to `slab_catch_max_deg`) you grab on instead of sliding away. Test:
  `tests/mountain_climb_test.gd` climbs every cliff band at several places round the mountain.
- **Move:** WASD along the wall. Hands and feet step by themselves to the best hold near where
  they want to be (`hold_magnet`), or smear on bare rock.
- **Leap:** Space plus a direction, up to `leap_distance`, aimed at a hold if there is one that
  way (it glows). Costs `leap_cost` grip. S + Space springs off backwards.
- **Pitons [Built 16 Dec, borrowed from Jusant and PEAK]:** X while climbing hammers a piton in at your hands (costs `piton_grip_cost` 12 grip and one Pitons item, 60 Bolts at Juniper's, no learning needed). When your grip hits zero, the highest piton below you (within `piton_max_fall` 14 m and `piton_max_side` 6 m) catches you instead: you hang there with `piton_catch_grip` 35. Hang still within `piton_reach` of a piton and you get grip back at `piton_rest_per_sec` (4), so you can rest and climb on; a piton never stops you climbing past it. Further than 14 m and it rips out. Letting go yourself (C) is never caught. X next to one of your own pitons (`piton_reach` 1.3 m) pulls it back out for 4 grip and gives you the item, so the limited stack can be reused. Hammering and the catch have sounds.
- **Let go:** C. Steering at a wall while falling catches it, for grip (`catch_cost`).
- **Pull up:** onto ledges and over the top, from the wall or from a jump on the ground.
- **Grip:** one shared meter. Moving drains `climb_drain_per_sec` x hold multiplier x weight
  factor; hanging still drains `hang_drain_share` of that. At zero you slip.
- **Rest:** standing on a ledge recovers `ledge_recover_per_sec` (25); hanging still on two jugs recovers slowly (`jug_rest_per_sec`, 3). Harder routes have a pair of rest jugs every 9 to 12 m.
- **Difficulty pass 16 Dec [Built]:** after Orange's playtest ("too easy") drain went 8 to 9 grip/s, jug rest 8 to 3, ledge recovery 35 to 25, hand holds are sparser (0.38 / 0.5 / 0.58 m per grade, so gaps become bare rock, which burns grip), and rests are rarer. `tests/climb_economy_test.gd` has a steady bot top every wall: the Extraction Tower now takes it down to about 19 grip (was 29), the 45 to 49 m walls to 14 to 18.
- **Loose holds [Built]:** yellow, hands only, on grade 2 (8%) and 3 (16%) routes. One crumbles `loose_crumble_sec` (1.1) after a hand takes it, costs `loose_grip_hit` (10) grip and the hand falls to bare rock; it grows back after `loose_respawn_sec` (30). Idea borrowed from Uncharted: read the route, keep moving.

| Under the hand | Drain x | Notes |
|---|---|---|
| Jug (teal) | 0.45 | Rest hold |
| Edge (pale grey) | 1.0 | Default |
| Sloper (purple) | 1.4 | Will get worse in weather [Suggestion] |
| Crimp (pink-red) | 1.8 | Fast direct lines |
| Bare rock | 2.6 | Go anywhere, but not for long |
| Loose (yellow) | 1.0 | Crumbles after about 1 s, hands only |
| Foot chip (dark grey) | n/a | Feet only |

- **Weight:** each kg adds `weight_drain_per_kg` (4%) to the drain. Backpack grows with weight.
  Loot is picked up by climbing or walking close to it.
- Falls over `hard_landing_m` stun you.

**Next climbing features** [Suggestion]: rope and anchors (a clip point every few metres
limits fall distance and loot loss); chalk as a consumable that refills grip; overhangs that
cost more; wall runs.

## 3b. Moving on the ground [Built]
- Third-person character using the Quaternius Universal Animation Library mannequin (CC0):
  idle, walk, jog, sprint, crouch, jump. WASD relative to the camera, Shift sprint, Ctrl walk,
  C crouch, Space jump, free mouse orbit camera that avoids clipping into rock.
- [Built] One model does it all: on a wall `TwoBoneIK3D` fades in and pulls the mannequin's hands
  and feet to the climber's limb positions. Shoulder and hip positions and `arm_length` (0.66 m)
  were matched to the mannequin's skeleton.
- [Suggestion] Next for the body: lean the hips into the wall when feet are high, turn the head
  toward the moving limb, and hand-grip poses on holds.

## 4. Gear and loot [Brief, prototype scope marked]
Practical items (chalk, shoes, rope, pitons, ice tools, gloves, stamina food) and valuables.
Better gear should widen options, not make new players helpless.
- [Built] Three loot items on spurs off the main line: Energy bars 2 kg, Lost camera 4 kg, Old ice axe 6 kg.
- [Suggestion] First gear set for the prototype: **Chalk** (refill one hand's grip, 3 uses),
  **Climbing shoes** (bigger foot snap radius), **Rope + 3 pitons** (place an anchor; a fall stops
  at the last anchor). Valuables are only worth money.

## 4b. Money, inventory, health and stamina [Built]
Full design and API in `docs/systems.md`. Orange confirmed (15 Dec 2026): **going down loses
the pack; the 2-slot chalk pouch is always safe.** Cash found on a run is an item ("Loose
Bolts") in the pack until you extract, so it can be lost; put it in the pouch to keep it.
- Currency **Bolts**, kept in the wallet (never lost). Starts at 250.
- Pack 12 slots, pouch 2 slots (max 2 kg each), stash 60 slots in your tent's chest at Base Camp.
- [Built] Your own tent (500 Bolts from Juniper): stash chest, cot, and a learning bench where Bolts
  buy blueprints (unlock better gear in the shop) and skills, in tiers. Details in `docs/tent.md`.
- Pack weight = climber's carried weight (grip drain), also drains stamina; 18 kg+ = no sprint.
- Health 100: hard landings hurt, ground combat calls `Vitals.damage()`. Injured under 30%.
- Stamina 100: sprint, jump, climbing drain it. Grip and stamina are separate (Orange, 15 Dec).
- Chalk tiers stack: ball +35 grip, liquid chalk 2 grip bars, chalk bucket 4 (spare bars are spent first, shown as outer rings). Trail mix adds bonus stamina (blue number) over your max.
- Consumables: chalk (Q, +35 grip), bandage / first aid (H), energy bar, water. I = inventory.
  **Hold to use** (Orange, 16 Dec): tapping Q, H or a belt number on a consumable only hints; hold it and a bar fills in the middle of the screen (chalk 0.5 s, food 1.2 s, bandage 2 s, first aid 4 s, tuning group Inventory); letting go cancels and keeps the item.
- Inventory screen (Orange, 16 Dec): **left-click** an item for a menu (Use, To belt / pouch / pack / stash, Split, Drop); Split asks how many with a slider and puts that many in another container, a new stack, or on the ground. **Right-click** sends the stack where it belongs after a short load bar (stash and pack swap; weapons and tools go to the belt). Dragging still works, and it is free placement: drop on an empty slot to put an item exactly there, on another item to swap places, on the same item to merge. Nothing auto-compacts.
- 5-slot belt = hotbar at the bottom (keys 1-5, mouse wheel): ice axe, rocks, flare pistol,
  chalk, bandage to start. HUD: compass at the top, a climbing watch at the top right (altitude, time, GPS bearing, day/night, headlamp, flare/chalk/medkit/piton counters), health and stamina bottom-right, grip ring
  on the right edge. Details in `docs/systems.md`.
- Test wall has a "Cash tin" (150 Bolts) low on the left.

## 5. Rivals and PvP [Brief]
Players can fight, ambush, steal, sabotage, bluff and ally, but climbing must not become griefing.
- [Suggestion] Prototype has **AI rivals only**: 2 or 3 climbers using the same four-limb rules
  with a simple planner, racing for the same caches and the extraction route.
- **Combat: Option B chosen by Orange (15 Dec 2026)**, full design in `docs/combat.md`.
  Guns only from a planted stance (ground, ledges), climbing gear on the wall. On the wall
  hits drain grip instead of health; the fall is the danger.
- [Built] Combat in the main world: left click uses what's in your hand. The ice axe is always
  in belt slot 1 (visible 3D tool, real swing, freeze frame, shake, flinch, sparks, sounds).
  Rocks are ground pickups thrown with F (on a wall you can break one off). The flare pistol is a
  pickup (more pickups add flares); right mouse aims with a crosshair, left click fires, planted
  stance only. Real guns from the Quaternius pack: a pistol and an automatic rifle with their own
  ammo, found as pickups at the lowest walls, planted stance only. Guns have magazines (mag / reserve on the hotbar, R reloads, auto-reload when empty). Hits show a hit marker, a tick and a damage number, never hit/miss text. An AI rival
  waits at each wall except the extraction, races you up it and throws telegraphed rocks.
- [Suggestion] Fairness rules for later PvP: no instant kills on a wall, sabotage only on gear
  (ropes, anchors) with a visible warning, and a grace window after a fall.

## 6. Extraction and loss [Brief]
- [Built] **Canyon Shuttle tunnels (16 Dec):** four road tunnels in the ridge (west Marlo, east Juno, north Nia, south Dax), the road ramping down to the valley, each with a dirt road, the yellow Canyon Shuttle parked at the mouth and a driver (Marlo, Juno). E on the driver opens the same talk window as Juniper and Old Mags: "Ride to Base Camp (120 Bolts)", "What is this place?", "How do I extract?" (the extraction tower is the proper way out, the shuttle is a paid shortcut) and "See you.". Choosing the ride pays and drives you back to Base Camp; if you're short it says so and the window stays open. The tunnel inside is one smooth arched rock lining (no slab seams): lit by lanterns at the mouth so the truck and driver are clear, fading to black about 14 m in, so you cannot see the end. It is a paid early exit, not an extraction: the pack comes home with you (like an extraction), but there is no extraction quest or record credit and the run's loot hand-ins are forgotten. Fare: the larger of `shuttle_fare` (120 Bolts) and `shuttle_fare_share` (20%) of the value you carry in pack, belt and pouch, loose Bolts excluded (tuning group "Canyon Shuttle", retuned 17 Dec so a rich haul pays more): taken from Bolts in your pack, belt and pouch first, then your wallet; if you can't cover it nothing is taken. `RoadTunnel` / `ShuttleDriver` in `scripts/map/`, mouths in `WorldTerrain.CAVES` after the three caves. Test: `tests/shuttle_test.gd`.
- [Built] Standing on top of the Extraction Tower extracts: it records time, weight and value.
  Nothing stops or locks: you can keep exploring. Other tops count as "SENT".
- [Suggestion] Extraction route = the hardest climb on the map, with a timed pickup at the top.
- [Built] Going down (0 health) loses the pack, keeps the chalk pouch; the pack is dropped as a
  bag other climbers could loot (`Inventory.pack_dropped`, not yet spawned in the world).

## 6b. Base Camp hub [Built, see `docs/base_camp.md`]
Orange (15 Dec 2026): a safe, neutral climbing village where new players start, collect quests,
buy, barter and gamble, then ride a van out to the open world. Separate scene from the map.
- [Built] `scenes/base_camp.tscn`, where returning players start (new players come from
  Getting Started, 6d): plaza with campfire, Juniper's Gear
  Loft (buy and sell), Old Mags at the Route Board (quests), Lucky Ray's Dice (gamble), Dusty's
  Canyon Shuttle (ride to `main.tscn`), tents, prayer flags and a 4 m Camp Boulder (V0). About
  90 m across, plaza 30 m wide: room for ~20 players.
- [Built] Talk with E, choose with number keys or the mouse. Quests: Warm-up, First Send,
  The Lost Axe, Pack Mule, Black Diamond, The V7 Project. Progress lasts one play session.
- [Built] `main.gd` reports every route sent and the tower extraction to quests. B rides back to
  camp (before extracting, the run's loot is lost).
- [Suggestion] Grades: V-grades for every route plus a trail-style mark (green circle V0-2,
  blue square V3-4, black diamond V5-6, double black V7+). Start Wall V3, map routes easy V1,
  medium V4, hard V6, the Extraction Tower V7 (the V7 Project quest).

## 6d. Getting Started (tutorial) [Built, see `docs/tutorial.md`]
Orange (15 Dec 2026): new players start in a separate tutorial area that explains the controls
with pop-ups, has a target dummy to practise on, and ends with a van to Base Camp.
- [Built] `scenes/getting_started.tscn`: a sandstone gully walked one station at a time: start
  camp, fallen log, a 4.5 m practice wall with an easy route, a weapons range with a training
  dummy, Dusty's van. A card on the left shows one step at a time (11 steps) with your current
  key bindings; it hides when tips are off. Walking ahead ticks off the steps you passed.
- [Built] The dummy reacts to the ice axe, rocks and flare pistol like a rival would (wobble,
  hit flash, hit text). No rivals and no expedition: nothing here can cost you your pack.
- [Built] `scenes/boot.tscn` is the main scene: new players go to Getting Started, everyone who
  finished or skipped it (hold Enter; N skips one step) goes to Base Camp. Saved in `user://progress.cfg`.
  Base Camp's pause menu has Replay Tutorial.

## 6c-1. Save slots and New Run [Built]
- Main menu: **Continue** (or Start on a first play), **New Run**, **Load Run**, Settings, Quit.
  Load Run lists every saved run with its name, date and time, and a summary (Bolts, quests done).
  Load or Delete (Delete asks "Sure?" once). New Run autosaves the run you were on, then starts a
  clean one (tutorial first) in a new slot, so nothing is lost.
- Esc menu: **Save Run** lets you name the run (the date and time are stamped on it) and saves over the
  current slot, or **Save as new**. **Main Menu** autosaves and goes back to the menu.
- The game autosaves into the current slot on exit (Quit, window close), every 3 minutes, and when
  leaving to the main menu. Your old single save moved into a slot called "Previous run".
- A slot is a copy of profile, quests, learning, map and tutorial progress in `user://saves/<id>/`.
  Settings, audio and best-time records are shared by every run. Code: `scripts/systems/save_slots.gd`
  (autoload `Saves`). Test: `tests/save_slots_test.gd`.

## 6c. Pause menu and settings [Built]
- **Esc** pauses the game and frees the mouse: Resume, Settings, Return to Base Camp (from
  the canyon; leaving before you extract costs the pack, same as B), Quit Game. Esc closes an
  open inventory or conversation first, then pauses on the next press.
- **Settings** (saved to `user://settings.cfg`, applied at once): brightness (a gamma curve
  over the whole screen, 50 to 160%), fullscreen; every key and mouse binding (two per action,
  the list comes from `Game`'s registered actions, so new actions appear by themselves; a key
  moved onto one action is taken off any other); mouse look sensitivity and invert Y;
  on-screen tips on or off.
- Code: `scripts/ui/` (autoloads `Settings` and `PauseMenu`). Test: `tests/ui_test.gd`.

## 6d. World map and pins [Built]
- **M** opens a painted top-down map of the 1 km world (hill shading, contours, forest dots). Wheel zooms, drag pans, Space finds you. Rebindable in Settings > Controls ("World map").
- **Raised caves and ledge camps [Built, 17 Dec]:** `RockButte` stages (terrain-sculpted rounded ledges, caves cut into the cliff) set into the ridge and mountain (Hollow Ledge, Wind Gallery, Sunstone Hollow, Kestrel Nest caves; Eagle Perch, Lizard Ledge camps). Climb a 16 to 26 m route (easy to hard) to a shelf; the loot and a climb-only chest are up there. See `docs/open_world_fill.md`.
- **Fog of war:** stages, cliff routes, caves and trails only appear once you have been there at least once (saved in `user://map.cfg`, autoload `MapData`). The extraction summit is always marked, since it is the goal.
- **Quest "?" markers (Red Dead style):** each active quest with a `place` in `quest_log.gd` shows a gold "?" on the map (with a search ring and distance), on the compass and floating in the world with its distance. Most sit a little off the place, inside the ring, since the quest happens "somewhere around" there; your dropped pack is exact. Ready quests lose their "?" (hand them in at Base Camp). No names float in the world. [Built]
- **Quest tracker:** top-left in Base Camp, the tent and the canyon, drawn in the same dark panel and cream/orange text as the backpack: gold "?" badge, title, progress, short text; a teal tick and "Hand in to ..." when done. [Built] Caps Lock minimises it to a small pill and expands it again. Expanded, K picks a quest and holding Backspace for 1 s abandons it (fail sound); the quest goes back to its NPC, who offers it again with progress reset. All three keys are rebindable in Settings. [Built]
- **Pins:** click the map to drop one (up to 6, oldest goes first), right-click to remove. Pins show on the map, on the compass and floating in the world, each with its distance.
- **Less clutter:** the compass only shows found places within 250 m (plus the extraction); the in-world stage marker shows only for the one place you face, and only if found. Names appear for the faced marker only.
- Code: `scripts/map/world_map_screen.gd`, `map_memory.gd`; test `tests/world_map_test.gd`.

## 7. World [Brief]
Sandstone walls and spires, ravines, arches, caves, abandoned climbing camps, cliffside bridges,
old lifts, lookout posts, summit platforms. Open and interconnected, with visible landmarks.
- [Built] **One 1 km x 1 km world** (`scripts/map/world_terrain.gd`, the Terrain node in
  `main.tscn`), built from one height function in 100 m chunks, about 4 s to load:
  - **The valley:** rolling ground, flat around the start wall, forest patches.
  - **The mountain** in the middle, four levels, each ringed by a cliff: Lower Shelf 30 m,
    Middle Terraces 75 m, High Camp 125 m, Summit 170 m. The upper levels lean north-east, so
    it's gentler on one side. Walking trails go up to the shelf and to the terraces; **above the
    terraces you can only climb** (the smoke test checks this by walking the whole map).
  - **The ridge** all round the edge: 190 m jagged cliffs, too much bare rock to climb out, and
    invisible no-climb walls behind the crest. Thick forest along its foot (trunks are solid) so
    the edge is a slog, not a running track.
  - **Three caves** in the ridge (`cave.gd`): a tunnel, a lit chamber with loot, and a 39 m
    climbing shaft up the back wall to a crystal grotto with rare loot.
    Each chamber also has a hole in the floor with a ramp down to a **pitch-black hall** 26 m
    underground, with a 17 m climb up its far wall to an alcove with rare loot. Daylight fades out
    as you go down (`underground.gd`), so you need the **headlamp**: L turns it on, one battery is
    3 minutes of light and the next goes in by itself (`scripts/systems/headlamp.gd`, numbers in
    the Headlamp tuning group). A headlamp and batteries lie by each cave entrance; batteries are
    common loot; new profiles start with a headlamp and two batteries.
  - Forest: about 12,000 MegaKit pines and broadleaf trees with ferns, grass, flowers and
    mushrooms underneath; past 160 m they swap to cheap cone stand-ins.
- [Built] **Stages and routes** (`scenes/map/`, placed in `map_stages.tscn`; the terrain
  flattens itself under each one, so moving a stage in the editor just works):
  | Ctrl + | Stage | Where | What it is |
  |---|---|---|---|
  | 1 | Practice Slab | Valley | Easy 9 m wall near the start; jump off the top onto crash pads. |
  | 2 | Abandoned Camp | Lower Shelf | Old climbers' camp: tents, crates up to a lookout deck, lots of common loot. |
  | 3 | Boulder Field | Lower Shelf | Jumping line over pillars, risky sprint line to rare loot. |
  | 4 | Red Spire | Middle Terraces | Medium 17 m spire; jump off onto crash pads. |
  | 5 | Lookout Hut | High Camp | Ranger's hut, the best loot outside the caves. Climb-only. |
  | 6 | Extraction Tower | Summit | Hard 30 m tower; topping it out ends the run. Ctrl+6 drops you on top just to look (doesn't extract). |
  | 7-9 | Echo Cave, Ember Grotto, Deep Hollow | Ridge foot | Caves. |
  Climbing routes up the cliff bands (`route_wall.gd`: a buttress with holds for its grade, a
  rest ledge every 8 m, its top level with the plateau): Shelf Route (easy, 28 m, valley to
  shelf), Terrace Crack (medium, 46 m), High Wall (medium, 49 m), Summit Headwall (hard, 45 m), Anvil Face and Gale Overhang (Expedition tier, ~65 m, stacked dynos and long roofs).
  Ctrl+0 goes back to the start. No signs or banners: the compass names the place you face, and a
  floating icon with the distance (the same as on the compass) shows places within 450 m. Each route is a `ClimbFace` (group `climb_faces`) that fills itself with
  holds by grade; rivals wait at every route but the extraction. Loot positions are `Marker3D`s
  in group `loot_spots` with a `tier` (1-3); `MapKit.LOOT` says what each tier holds.
- [Built] **Easier ways up, cover and lost gear** (Orange's playtest notes):
  - The start wall is the front face of a solid **crag** 14 m high (`WorldTerrain.crag_height`):
    climb the face, or walk round and up the gentle slope behind it.
  - Six **scramble trails** (steeper and narrower than the main trails) lead up each cliff band
    as far as High Camp, so you can go anywhere but the Summit without a route. The routes still
    hold the best loot, plus the caves.
  - About 1,700 **boulders** (`forest.gd`) for cover, with real collision.
  - About 60 **lost gear** spots (`lost_gear.gd`): abandoned packs, collapsed bivvies, crashed
    drones, dropped rope, old stoves and spare crash pads, each a loot spot. Tier 1 in the
    valley, better with height.
  - **Crash pads** (`MapKit.crash_pad`, group `crash_pads`) at the foot of every route and by
    structures: landing on one costs no health and no stumble (`Player.landed_on_pad`).
- [Suggestion] Next for the world: a map screen (M) with your position, a few rope bridges
  between terraces, water (a stream and a waterfall off the shelf), wildlife and wind sounds,
  and weather that makes the high levels harder.

## 8. Art direction [Brief]
- [Built] The start wall and the boulders round it come from `canyon.gd` (with `open_world` on,
  it skips its old ring of cliffs and mesas); everything else is the WorldTerrain. Warm sandstone
  cliffs banded by height, olive valley floor, sandy plateaus, light haze so the far ridge shows.
- [Built] Canyon dressed with a subset of Quaternius' Stylized Nature MegaKit (CC0): boulders
  framing the wall and canyon sides, distant mesas, dead and twisted trees, grass, plants and a
  path of stones; the wall uses the kit's desert rock texture.
Stylized soft-shaded 3D (not realistic, not strictly low-poly). Sandstone orange, rust, coral,
peach, dusty pink; pastel blue, lavender and pale pink skies; vivid orange accents for gear, UI
and route markers; golden-hour light. Compact stylized climbers with colourful backpacks.
- [Built] Placeholder primitives in that palette; distant mesas; warm sky and haze.
- [Built] Day-night cycle (16 Dec): 20 real minutes per day, starts at 9:00. Dusk brings a moon, stars, fog, lit camp lanterns and rest-ledge lamps, rival headlamps and fireflies near the ground. [Suggestion] later: let night be the soft raid timer, make rivals slower or more cautious in the dark.
- [Built] Climber look: the UAL mannequin is dressed in code (helmet, goggles, pack with rope
  coil, harness, chalk bag) with three colour directions; Orange chose A "Canyon Scout" (teal, orange gear) for the
  player, B and C are kept as rival colours. F3 cycles them. Details and reasoning
  in `docs/character.md`.
- [Suggestion] Free sources: Kenney and Quaternius for characters and props, Poly Haven for
  sky and rock textures, freesound.org for wind, chalk and rockfall.

## 9. Prototype plan [Suggestion, follows brief section 10]
1. **Climbing feel (now):** the 3D test wall. Done when: climbing it is fun with grey boxes.
2. **Risk and gear:** rope and anchors, chalk, shoes, fall loss, pack weight tuning.
3. **Compact canyon:** three walls, caches off-route, one extraction climb, third-person walking.
4. **AI rivals:** two climbers racing you to caches and the extraction.
5. **Between runs:** simple loadout and stash screen, sell valuables.
6. **Multiplayer presence:** only after the above is fun.

Key question (brief): is climbing under pressure, while carrying loot and watching for rivals,
fun enough to drive repeated expeditions?

## 10. Open questions [Brief]
Camera mode; players per expedition; map structure; sabotage rules; death and
loot loss rules; fixed or rotating extraction routes; biomes beyond desert; progression type;
solo vs squads. Claude's leanings are noted as [Suggestion] above where relevant.

## Death and retry [Built 16 Dec]
- Going down drops your pack and belt as a **bag** where you fell, with a tall amber beam. The 2-slot pouch and the stash are always safe.
- Press `/` to try again: the bag is still there. It is a 3D hiking backpack: press E to open it next to your inventory (see everything inside; right-click an item, left-click for a menu, or drag it across) or hold E to take it all. Walking over it does nothing. What doesn't fit stays in the bag. Go down again with a loaded pack before you recover it and the old bag is lost for good. The bag is kept in memory only.
- A retry after going down starts with a **starter kit** (chalk, energy bar, bandage), once per trip (until you extract or visit Base Camp), so you are never empty-handed.
- Leaving with B before extracting abandons the pack (no bag, no kit).

## The tower race [Built 16 Dec, soft version]
- A rival now climbs the Extraction Tower too. It waits at the foot until you come near or start climbing, then races you up at `race_rival_speed` (0.7 m/s, slower than other rivals so a good run wins).
- Top out before it and extracting pays a **race bonus** (`race_bonus_bolts`, 100). If it got there first there is no bonus, but you can still extract. It still throws rocks at you on the way, like any rival.
- Orange picked rivals over a timer (coordinator call while Orange was away, 16 Dec); a soft raid timer is still an open option. Tune both in F1 (Race, Rival groups).

## Quests [Built, extended 16 Dec]
- Progress is saved (`user://quests.cfg`). Quest types: send (top out a route), fetch, extract (loot value), and **event** (counted while the quest is active: `piton_placed`, `piton_caught`, `race_won`, `bag_recovered`).
- New in Juniper's book: **Anchor Point** (3 pitons, reward 120 Bolts and 2 pitons), **Saved by the Peg** (let a piton catch you, 200 Bolts and 3 pitons), **Go Back for It** (recover your death bag, 100 Bolts and 2 energy bars). Old Mags: **Race Day** (beat the tower rival, 300 Bolts and 3 chalk). All open after First Send (Saved by the Peg after Anchor Point). The tracker shows counts like (1/3).

- [Built] Rivals can be killed (guns, or the ground and a fall); they leave a backpack you loot with E, and return later.
- [Built] Z holsters everything. Climbing is easiest with the ice axe, normal empty-handed, and hardest with a gun in hand.


## Backpack tiers and shoes [Built]
- Backpacks (tier 1 starter, tier 2 Alpine, tier 3 Expedition): more slots, a higher "heavy" limit before sprinting stops, and the same load feels lighter for grip and stamina drain. Bought once at Juniper's after learning the blueprint at the tent bench.
- Shoes: one worn pair, kept if you go down. Grip shoes add grip rings that refill on the ground, speed shoes move you faster, combos mix speed, stamina, carry and grip. Numbers: ItemDB "shoe" entries and tuning group "Tent and learning".

## Loot shuffle [Built 17 Dec]
- Every loot spot is always there, but what lies in it is drawn fresh from its tier each time the world is built (each deploy). Tier pools are `MapKit.LOOT`: common (food, chalk, pitons, small cash), good (rope, first aid, camera, 120 Bolt tin) and rare (geode, 350 Bolt tin, old ice axe). Orange's call: shuffle the finds, not the places.
- `MapKit.seed_loot(n)` fixes the draw for tests. Test: `tests/loot_shuffle_test.gd`.

## The storm [Built 17 Dec, soft version]
Orange's call (17 Dec): a soft storm, not a hard timer, with a Fortnite-style closing zone. Runs should last about 20 minutes.
- `Storm` (`scripts/map/storm.gd`, added to the canyon by `main.gd`; not in Base Camp or the tutorial). `storm_start_sec` (480 s, retuned 17 Dec) after you deploy, a warning shows at 60 s before, then a wall of weather closes in on the open exit over `storm_close_sec` (360 s), from `storm_start_radius` (600 m) down to `storm_end_radius` (60 m).
- Outside the wall you are in the storm (it builds up over 40 m past the wall): grip drains `storm_drain_extra` (50%) faster, rivals throw `storm_throw_boost` (2x) faster, fog thickens and darkens, wind rises, rain streaks fall. Orange (17 Dec, later): the closer the wall gets the worse it bites. In the storm stamina drains (`storm_stamina_drain`, 4.5/s) and health ticks away (`storm_health_drain`, 0.6/s, once a second), both growing up to `storm_late_factor` (2.5x) as the zone closes, and health never falls below `storm_health_floor` (15), so the storm alone can't kill you. Forgiving on purpose; all in the F1 Storm group.
- A line at the top of the screen counts down ("STORM IN 0:45"), then shows how far the wall is, or "IN THE STORM  exit 240 m". Group "Storm" in F1 holds the numbers; `storm_enabled` turns it off.
- The zone centres on the extraction route (`Storm.center`); a later change can move it to a rotating exit. Test: `tests/storm_test.gd`.

## Run log [Built 17 Dec]
Every trip into the canyon adds one line to `user://runs.csv` (`RunLog`, `scripts/systems/run_log.gd`; on Windows under `%APPDATA%\Godot\app_userdata\`): when, outcome (extracted, shuttle, died, abandoned), seconds, loot value, kg, cause of death, and whether the storm had started. It exists so Orange's playtests can be read as numbers (is a run about 20 minutes? do people die before or after the storm?). Test: `tests/run_log_test.gd`.

## Three summit exits [Built 17 Dec]
Orange (17 Dec): rotating exits are fine as long as all of them are equally difficult.
- Three identical towers stand in a row on the summit (`TowerWest`, `ExtractionTower`, `TowerEast` in `map_stages.tscn`, 26 m apart, `exit_id` 0, 1, 2). Each deploy `MapStages` picks one (`open_exit`); that one is the **Extraction Tower**: orange landing pad, smoke beacon, map and compass marker, extraction on top-out, the storm zone and the rival race all use it. The other two ("West Tower", "East Tower", "Centre Tower") are dormant: grey pad, no beacon, topping out only counts as a send.
- Equal by construction: same size, grade, width and the same hold layout (every face is generated from `FACE_SEED`), standing on the same flat summit. `tests/exits_test.gd` has the steady bot climb all three and checks the grip used and the time match (32 lowest grip, 26 s each today). Only the rocks round each tower's foot differ.
- You always have to climb the mountain to reach the summit first, so the approach is the same too. A message at deploy tells you which of the three (west, middle, east) is open; look for the orange smoke.
- Force one for testing: `MapStages.force_open = 1..3` (the exits test and screenshot tool take an index 0 to 2).


## Route pitches: dyno, roof, slab [Prototype 17 Dec, see `docs/route_pitches.md`]
- A `ClimbFace` can be cut into pitches with `pitch_plan` (e.g. `["plain:4", "dyno:6", "roof:5", "slab:6"]`). The rock and holds follow the face as it leans out or back.
- Dyno: rest ledge, jugs to hang on, then a pale polished band you cannot climb, only leap across (Space) to the catch hold. Roof: a 25 degree overhang, full grip drain, over the lip onto a deep ledge. Slab: leans back 24 degrees, cheap on grip but sparse, crumbly chips and no rest jugs.
- Test wall: Proving Wall, about 50 m from the Practice Slab (Ctrl+teleports: walk there from the start). Numbers are in the tuning group "Route pitches".

## World clock and the storm [changed 17 Dec, Orange's playtest]
- The day-night cycle is a world clock that never restarts: it keeps running while you are in Base Camp, the tent or a menu (`DayNight.advanced_hour`, catch-up on the next canyon load), so riding out at a different time of day starts the trip at that time of day. Only a New Run resets it.
- The storm runs on how long you have been out in the canyon, not on extracting: topping out the Extraction Tower no longer stops it, so roaming the open world after the exit still brings the storm in. A new trip (retry or a new ride out) starts a new storm. The exit area stays inside the safe zone.


- [Built] **Fly, noclip and the tuning panel (17 Dec):** debug tools for exploring fast. Double-tap Space to fly (Space up, Ctrl down, Shift faster, double-tap to land), `noclip` in tuning group "Debug" lets you fly through the world. The F1 panel has fold-away sections, search, and pinned cheats; the mouse wheel never edits a slider. Test: `tests/fly_panel_test.gd`.
- [Built] **Cheats everywhere (17 Dec):** the F1 panel, God mode, Fly and Noclip work in every scene with a player (Base Camp, tent, tutorial, open world) in debug builds or exports with the `cheats` feature; a release build without it has none.

## Shader looks (Look autoload)
`scripts/look/` holds a full-screen grade pass (`look_post.gdshader`) drawn behind the HUD plus glow on every
WorldEnvironment. Presets: Off, VERTEX (signature, default: palette ramp, stepped rock light, strata, warm rim, sun halo, peach haze), Golden Hour, Storybook (colour bands + ink edges), Logo Glow. Style guide: `docs/art_style.md`.
F4 cycles them in game; the choice saves to `user://look.cfg`. `tools/look_shots.gd` renders a scene under every preset.
- Walls have no walk-down ramps any more (17 Dec, Orange): you jump off and land on a field of crash pads in front (`MapKit.landing_field`), which takes no fall damage.

- Base Camp has the same day-night cycle (Orange, 17 Dec): `CampBuilder` adds the canyon's sky and `DayNight` to the camp, so the sun, moon, stars, fog tint and fireflies follow the shared world clock. Every camp lantern, lamp and the campfire light is a `NightLight` (off by day, on after dusk). Test: `tests/camp_daynight_test.gd`.

## Economy pass [17 Dec]
A simulation of 2000 containers per kind and tier showed average contents worth 180 to 540 Bolts at list value, so four crates funded the whole shop. Retuned (guesses for Orange to judge): loose Bolts in chests and backpacks times `loot_bolts_scale` (0.4), and the stash and Juniper pay `sell_ratio` (0.4) of an item's value (`ItemDB.sell_value`). Shop prices and quest rewards are unchanged. Aim: the tent after one to two good runs, the big pack after about five.

## Run summary [Built 17 Dec]
Extracting (and going down) now shows a stats block (`RunSummary`, `scripts/ui/run_summary.gd`): time out, climb time and best, highest point, routes sent, time in the storm, loot kept and Bolts banked (or, after a death, what the bag holds and what took you down). The numbers come from `main.gd run_stats()`. The win panel stays up 30 s. Also fixed: the run log's seconds column was measured from game launch, not from deploy. Test: `tests/run_summary_test.gd`.

## Extraction finale [Built 17 Dec]
The tower climb was only about 26 s, so the end of a 10 minute run was thin. Two additions (tuning group "Extraction finale"): on the open tower's upper part (`finale_gust_from_m`, 10 m up) a **gust** knocks `finale_gust_grip` (10) off every `finale_gust_interval` (6 s, jittered) but never below `finale_gust_floor` (15), so it pressures without throwing you off; and topping out lights the beacon and you must **hold the pad `extract_hold_sec` (6 s)** before the run ends (countdown flashes and the beacon and countdown sounds play; stepping off resets it). 0 turns the hold off. Rivals and the storm can reach you on the pad. Test: `tests/finale_test.gd`; long tests set the hold to 0.
