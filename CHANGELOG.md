# VERTEX: changelog

## 18 Dec 2026: valley crags rebuilt as sculpted rock towers
- Orange: the crags still looked like boxes. Old Sentinel, Chalk Needle, Twin Fins, Weathered Tooth, Hawk Stack and Broken Anvil are now free-standing `RockButte` towers sculpted into the terrain (rounded, eroded, flat summit with flag, finds and a climb-only chest), same as the ridge sites. `Crag` and `tests/crag_test.gd` are gone; `tests/cliff_test.gd` covers all 16 sites. Hawk Stack moved to flat ground (its old spot was against the mountain foot). Pitch variety (dyno, roof, slab) is lost on these routes. `tests/pitches_test.gd` now accepts standing within 0.45 m of the top.

## 18 Dec 2026: ridge and mountain sites rebuilt as sculpted rock
- Orange: the ten raised caves and ledge camps looked like square blocks stuck on the wall, some mirrored, some floating. They are now `RockButte` stages (`scripts/map/rock_butte.gd`) that sculpt a rounded, eroded ledge into the terrain itself (`WorldTerrain._butte_height`), so the rock is the real cliff. Routes (`TerrainFace`) put holds on the actual surface. Caves are cut into the cliff behind the ledge (`WorldTerrain._find_raised_mouths`), closed and lit, with loot and a chest. Fixed the mirrored orientation (a rotation matrix with swapped terms). `CliffCave` is removed. Trade-off: a heightfield cannot overhang, so these routes lost their roof pitches. Tests: `cliff_test`, bot climbs of all 10, prop/ground.

## 17 Dec 2026: climbers, items and UI on the VERTEX style
- Orange: everything should read as one game. Climbers, rivals and NPCs (`climber_body.gdshader`) and all item pickups and gear (`assets/look/vertex_prop.gdshader`, `PropStyle.material`) now use the same stepped sun, warm rim and violet shade as the rock, and fall back to plain lighting with F4 Off. Climbers carry a quickdraw and cam rack on the harness gear loops (slings from `ClimberLook.rack_a/b/c`, from Orange's gear photos) and a tapered chalk bag. HUD, menus, inventory and dialogue panels moved to the plum + apricot hairline palette (`UiStyle`, `MenuStyle`); inventory slot kinds use palette colours. The "E Pick up" prompt sits in a pill so it reads on any background. HUD layout is unchanged. Item icons re-rendered. Shots: `tools/restyle_shots.gd`, `tools/restyle_items.gd`.

## 17 Dec 2026: every NPC uses the portrait talk card
- Orange: resting climbers (Tess, Finn, Ida, Otto) and traders (Rook, Wren, Big Bram, Sable, Old Hollis) out on the map now talk through the same card as Base Camp (portrait, name, clickable choices). Shuttle drivers already did. `TraderDesk` owns a `DialogueBox`; their lines live in `scripts/traders/world_talk.gd` (forwarded from `CampDialogue.node`).
- Campers: "Got any tips?" gives a random tip (never the same twice in a row) from their own list, a few extras each and 14 shared tips. Traders: "What are you buying?" opens the sell screen, "Any advice?" gives tips too. The prompt reads "E  Talk to ..." for everyone.
- Fix: the card shrinks back to fit when the choices change. Test: `tests/trader_test.gd` talks to all nine.

## 17 Dec 2026: signature VERTEX art style
- Orange: make the game look like its own thing, not assets thrown together. Style guide in `docs/art_style.md` (palette ramp, light, materials, outlines). New default look preset **VERTEX** (F4 cycles: Off, VERTEX, Golden Hour, Storybook, Logo Glow). Post pass maps warm pixels onto the plum-crimson-orange-apricot-cream ramp (cool accents kept), ink edges, sun halo, light grain. One rock shader for all stone (`assets/terrain/vertex_rock.gdshader`, via `MapKit.rock_shader`) and the terrain shader share stepped sun light, canyon strata and warm rim (`vertex_toon.gdshaderinc`), driven by global uniform `look_toon` (set by `Look`). Peach aerial haze. `tools/art_shots.gd` takes vista shots per look.

## 17 Dec 2026: four cliff caves and perches on the mountain
- Orange: more to find on the mountain itself. `CliffCave` stages set into the mountain's cliff bands: **Ranger's Nook** (Lower Shelf, ledge camp, easy), **Terrace Hollow** (Middle Terraces, cave, medium, dyno), **High Camp Cave** (High Camp, cave, hard, dyno + roof) and **Skyline Perch** (High Camp, ledge camp, medium, slab). Placed with `tools/cliff_probe.gd`. Forest undergrowth no longer lands on steep cliff feet (`Forest._level_round`), which had put logs and plants into the ground. Tests: `tests/cliff_test.gd` (now 10 sites), bot climbs of all four.

## 17 Dec 2026: six valley crags
- Orange: more places to go in the empty valley. Free-standing sandstone crags (every side is rock), each a climb to a flat summit with a flag, finds and a climb-only chest: **Old Sentinel** (easy, 14 m), **Chalk Needle** (easy, 16 m), **Twin Fins** (medium, slab), **Weathered Tooth** and **Broken Anvil** (medium, dyno), **Hawk Stack** (hard, dyno + roof, 26 m). `Crag` (`scripts/map/crag.gd`), placed in `map_stages.tscn`, faces the mountain. Tests: `tests/crag_test.gd`, `tests/pitches_test.gd -- "Hawk Stack"`. Probe for flat sites: `tools/crag_probe.gd`.

## 17 Dec 2026: raised caves and ledge camps on the ridge
- Orange: the map felt empty in places. Six new climb-only places on the outer ridge: **Hollow Ledge** (west, cave, medium, dyno), **Wind Gallery** (north, cave, hard, dyno + roof), **Sunstone Hollow** (north, cave, medium, slab), **Kestrel Nest** (south, cave, hard, slab + roof), **Eagle Perch** (east, ledge camp, easy) and **Lizard Ledge** (south, ledge camp, easy). Each is a 22 to 26 m route up a sandstone buttress to a shelf; a cave has a doorway into a closed lit chamber with loot and a chest, a camp has a bivouac, a chest and a view. `CliffCave` (`scripts/map/cliff_cave.gd`), plan and tools in `docs/open_world_fill.md`.
- Chests up there are `climb_only`: `MapKit.container_spot` marks them, `CombatWorld` fills them, walking rivals skip them. Tests: `tests/cliff_test.gd`, `tests/pitches_test.gd -- "Hollow Ledge"`.

## 17 Dec 2026: less screen clutter (NPC talk card, name tags, tips)
- Orange: the talk window left the middle of the screen. `DialogueBox` is now a card on the right edge (under the climb watch in the canyon) with a live portrait of the speaker (`PortraitView`: a second copy of the NPC in its own tiny 3D world, rendered only while talking), their name, role and lines.
- NPCs show only their **name** above their head (out to `tag_range`); the role line ("Route board: quests") fades in when you are within `role_range` (6 m) of them.
- The controls list in the bottom-left is gone from the world, Base Camp and the tent (the tutorial card and Settings > Controls keep it). Instead `TipToast` fades short tips in and out bottom-left: walking up to an NPC (once each) and walking at a climbable wall (every 2 min at most). They follow the "Game tips" setting.
- Tests: `tests/base_camp_test.gd` (portrait, card on the right, role line distance, NPC tip, no controls list).

## 17 Dec 2026: tuning panel and cheats work everywhere
- Orange: F1 panel, God mode, Fly and Noclip in Base Camp, the tent and the tutorial too, not only the open world. `DebugPanel.attach(scene, climber)` is called by `Expedition.attach` (open world, tutorial) and by Base Camp and the tent. Cheat switches carry over between scenes. A small "FLYING" line shows while you fly. The panel frees the mouse itself and gives it back when it closes.
- **No cheats in release builds:** `DebugPanel.cheats_allowed()` is true in the editor and debug builds, or when the export has the custom feature `cheats`. The Windows preset now has `custom_features="cheats"` (Orange's playtest exes). For a Steam build, empty that field in `export_presets.cfg`: the panel, F1 and fly vanish and `Player` forces god mode, infinite grip, fly and noclip off. Test: `tests/fly_panel_test.gd`.

## 17 Dec 2026: fly and noclip, new tuning panel
- **Fly (Debug group, `fly_enabled`, off by default: tick "Fly" in the F1 Cheats box):** double-tap Space on foot to fly like Minecraft creative. Hold Space to rise, Ctrl to sink, Shift to go faster (`fly_speed`, `fly_fast_multiplier`, `fly_double_tap_sec`); double-tap Space again to land, or sink onto the ground. No fall damage after flying. **Noclip** (`noclip`) lets you fly through rock and trees; it only applies while flying so you can't drop through the world on foot. `Player.flying`, `set_flying()`.
- **Tuning panel (F1 / `) rebuilt:** sections fold (state remembered), a search box finds a setting by name, section or its description, quick Cheats (God mode, Infinite grip, Fly, Noclip) stay pinned on top, typed values, changed settings turn orange with a reset arrow, whole-number sliders now show up, hover shows the doc comment. The mouse wheel no longer changes sliders; it only scrolls the list. Test: `tests/fly_panel_test.gd`, shots: `tools/panel_shots.gd`.

## 17 Dec 2026: world audit, props sit on the ground
- New `tests/prop_ground_test.gd` checks every prop and forest instance against the ground. Fixed props hanging over cliff edges on stages (`MapStage.settle`), cave dressing floating in rock, lost-gear camps hovering on slopes. Report: `docs/world_audit.md`. Tools: `tools/cam_shots.gd`, `tools/shots_at.gd`.

## 16 Dec 2026: backpack tiers and equippable shoes
- **Backpacks**, bought once at Juniper's, best one counts: tier 1 starter (12 slots, heavy at 18 kg), tier 2 Alpine pack (+3 slots, heavy limit x1.35, load feels 15% lighter, learn at the bench, 450 Bolts), tier 3 Expedition pack (the old big pack: +6 slots, x1.8, 30% lighter, 900 Bolts). "Feels lighter" scales grip and stamina drain (`Vitals.felt_weight()`). Tuning group "Tent and learning".
- **Shoes**: one worn pair (right-click, or Wear in the item menu; FEET row under the pouch). Worn shoes survive going down. Grip shoes (Rental / Crag / Comp: +0.5 / +1 / +1.5 grip rings, topped up whenever you stand on the ground), speed shoes (Trail / Fell / Peak runners: +8 / 14 / 20%), combos: Approach shoes (speed + stamina), Haul boots (stamina + carry), Send kicks (grip + speed). Stats live in `ItemDB` ("shoe"); `Inventory.shoes`, `wear_from()`, `take_off_shoes()`, `shoe_stat()`. Tier 1 pairs are always sold, tiers 2 and 3 need bench blueprints.
- Learning bench columns now scroll. 10 new models and icons. Test: `tests/gear_test.gd`, shots: `tools/gear_shots.gd`.

## 16 Dec 2026: summit ration (tier 3 food, second wind)
- New tier 3 food `summit_ration` (Juniper, 110 Bolts, blueprint needs Trail mix): refills stamina fully, adds 40 bonus stamina and a 30 s **second wind**: passive stamina regen (4/s, also on the wall; a pale blue "SECOND WIND 30s" chip shows). Tuning: `summit_ration_bonus_stamina`, `second_wind_regen_per_sec`, `second_wind_seconds`. Model in `loot_model.gd`, icon rendered. Test: `tests/boost_test.gd`.

## 16 Dec 2026: Shuttle on all four sides, trucks on the ground
- Orange: Marlo's truck floated high above the ground (the tunnel mouth sat on a shelf over a cliff). `WorldTerrain._grade_road` now grades a 70 m ramp from each road tunnel down to the valley, `RoadTunnel` lays the dirt road as a ribbon that follows it, and the truck and driver stand on the terrain height. Trees keep clear of the road. New tunnels north (Nia) and south (Dax): a shuttle on all four sides. Test checks truck, driver and a walkable ramp.

## 16 Dec 2026: Canyon Shuttle road tunnels (paid early exit)
- Four tunnels in the ridge that look like road tunnels, not caves: a dirt road runs out of the mouth, the yellow Canyon Shuttle (with the VERTEX logo) is parked there, and a driver (Marlo west, Juno east) stands beside it. Press E to hear the fare, hold E to pay `shuttle_fare` (120 Bolts) and ride back to Base Camp with your pack. Not an extraction: no quest or record credit. Bolts come out of pack, belt and pouch first, then the wallet.
- New: `RoadTunnel`, `ShuttleDriver` (`scripts/map/`), `WorldTerrain.shuttles`, tuning group "Canyon Shuttle", `tests/shuttle_test.gd`, `tools/shuttle_shots.gd`.

## 16 Dec 2026: better chalk and food tiers stack on top
- Liquid chalk refills grip and lays a spare full bar on top (2 bars); the chalk bucket lays three (4 bars). `Climber.grip_reserve` is spent first (`drain_grip()`, also used by hits and axe swings), the grip ring draws one outer ring per spare bar with an "x2/x3/x4" count. Usable at full grip until you are coated to that tier.
- Trail mix refills stamina and adds up to 30 bonus stamina over your max (`Vitals.stamina_bonus`, spent first, cap 60): a pale blue "+30" and a thin bar on the stamina row.
- Tuning: `liquid_chalk_extra_bars`, `chalk_bucket_extra_bars`, `trail_mix_bonus_stamina`, `bonus_stamina_max`. Test: `tests/boost_test.gd`.

## 16 Dec 2026: real models for lost-gear spots (art pass 7)
- The red blocky pack, the tarp-and-fire-ring bivvy and the stove in `LostGear` are now Kenney Nature Kit models (tents, stone fire ring, log, fire pit, pot, log stack, stone cairn) plus the Saraskau backpack. Orange picked these from screenshots. Drone, rope and crash pad are still primitives. New tools: `tools/lost_gear_sheet.gd`, `tools/model_sheet.gd` for approval screenshots.
## 16 Dec 2026: a loading picture for every destination
- Orange's three new pictures: entering the tent (`Loading Screen_Basecamp_to_Tent.png`), arriving at Base Camp from the tent, the canyon without extracting, the tutorial or the menu (`Loading Screen_Basecamp.png`), and entering the tutorial (`Loading Screen_Tutorial.png`). `LoadingScreen.ART_FOR_SCENE` maps each destination to its picture; the van ride and extraction pictures are unchanged.
- Tent doors are no longer the 0.4 s quick hop (they hold the normal 1.6 s so the picture is seen). Quick same-scene reloads still use the random pool, and every named picture is kept out of it.

## 16 Dec 2026: day-night cycle with night lighting
- `DayNight` (`scripts/daynight/`, made by `Canyon` next to the sun) runs a 24 hour clock: `day_length_minutes` (20) real minutes per day, start hour 9. The sun arcs and warms at dawn and dusk, a cool moon light takes over, ambient light and fog go deep blue. The sky is `night_sky.gdshader`: the same hazy panorama by day, stars and a moon at night. The clock is static, so it carries over between scenes. Base Camp is not on the cycle yet.
- `NightLight.tag(light)` marks any light as a night light (switched on at dusk, off at dawn, optional flicker, distance fade). Used by: lanterns on the Abandoned Camp tents, on the Red Spire and Extraction Tower rest ledges and in the Lookout Hut; the camp fire (stronger at night); every rival's headlamp (`NightLight.headlamp`, a bulb, beam and glow); the fireflies.
- `Fireflies`: glowing specks (particles) drift near the ground around the camera at night, plus `firefly_lights` real lights that wander and blink. Off high on a wall.
- The time goes to the climbing watch (`ClimbWatch.clock_hours`, hidden when there is no cycle). `show_clock` (off) is a plain fallback label. Key T jumps 3 hours (test). Underground still dims everything: it now tells DayNight how dark it is instead of writing to the environment itself.
- Tuning group "Day and night" (F1 panel). Test: `tests/day_night_test.gd`.

## 16 Dec 2026: Z holsters, hands affect climbing
- New action `holster` (Z, rebindable): empty hands, `Inventory.selected = -1`. Grip drain on a wall: axe x0.85, empty x1, gun x1.6 (tuning `axe_hand_drain_mult`, `gun_hand_drain_mult`).

## 16 Dec 2026: piton rest (fix from Orange's playtest)
- Orange: after placing a piton "it keeps pulling me back". Cause: a catch left 35 grip, climbing on drained it in about 3 m, and the next slip was caught by the same piton again, so you could loop below it with no way to recover. Now hanging still within reach of a piton gives grip back (`piton_rest_per_sec` 4), and the catch message says so. Test: `tests/piton_test.gd` (rest, and climbing past a piton).

## 16 Dec 2026: trader window redone, wild prices above Base Camp
- The trader window (Orange's feedback: it filled the screen and couldn't scroll) is now a titled panel, "WREN · Curio hunter": your pack on the left, a "for sale" table on the right. Drag or click a stack across (right click for one), the tile shows its price, the footer shows the total and what Base Camp would pay, then Sell. Also Clear table, Sell everything and Tuck Bolts in pouch. Grids scroll.
- Traders now pay **more** than Base Camp (`trader_pay_rate` 1.15, +5/10/15% up the mountain, +20% for what they collect) instead of less. The risk is unchanged: the cash is Loose Bolts in the pack.

## 16 Dec 2026: the climbing watch HUD
- The top-right route card is now the **climbing watch** (`scripts/ui/climb_watch.gd`, `ClimbWatch`, drawn by `Hud`): altitude, run time, best time, a GPS bearing, a time-of-day slot (sun or moon icon and clock), the headlamp (icon, charge bar, light left, spare batteries) and a counter row for flares, chalk, medkits and pitons (only what you carry). Add gadgets by adding a line to `ClimbWatch.COUNTERS`.
- The day-night cycle hooks in by setting `ClimbWatch.clock_hours` (0..24); -1 hides the slot.
- The headlamp's own bottom-right label is gone (it sat on the "HEAVY PACK no sprinting" chip). Its messages ("Headlamp battery flat") show as a line on the watch. The lamp joins group `headlamp`.
- The hotbar item name and hint now show for 2.5 s after you pick a slot (or the item changes) and fade; hovering a slot with a free mouse shows it too.

## 16 Dec 2026: remove the mint-green cacti
- Orange: the Kenney cacti looked bad. Removed from `Forest.DESERT` and deleted from `assets/nature/kenney_nature_kit/`. Dry plants, logs and stumps stay.

## 16 Dec 2026: free slot placement (pack, pouch, stash)
- Items stay in the slot you put them in: drag onto an empty slot to place it there, onto a different item to swap places, onto the same item to merge stacks. Nothing slides up to fill gaps. New items take the first empty slot. Positions are saved (`Inventory._place`, `_trim`; empty slots are kept in the profile). A swap that doesn't fit (a heavy item into the pouch) is refused and nothing moves.
- Test: `inventory_test` "free slots".

## 16 Dec 2026: ground detail round every stage (art pass 6)
- `MapStage._dress_ground` scatters pebbles and dry grass over each stage's flat pad (own random numbers, so no stage prop moves). Non-colliding, so routes and the combat test are unaffected. Fog and sky are left to the day-night cycle thread.

## 16 Dec 2026: boulders match the cliffs (art pass 5)
- MegaKit `Rock_*` boulders were bright yellow. `MapKit.stone_up` / `boulder_material` give them the dusty stone rock material in stages, the canyon and the forest's boulder batches. Combat test (all stage wall climbs) passes.

## 16 Dec 2026: killable rivals
- Rivals have health (`rival_health`, 100). Bullets always cost health; axe and rocks only on the ground; a long fall too. At zero the rival disappears and leaves a `RivalBag` (E opens it in the inventory panel, hold E takes all). It returns at the foot of its route after `rival_respawn_sec` once you're away. Test: end of `tests/combat_test.gd`.

## 16 Dec 2026: camp props and dustier rock (art pass 4)
- Abandoned Camp uses the Saraskau camping models (`MapKit.camp_prop`, tents with collision, cauldron, chairs, sleeping bags, packs, a sign). The old box tents stay as a fallback if the model is missing.
- All rock (cliffs, stage walls, terrain slopes) now uses `assets/terrain/rock_dusty.png`, the desert rock texture desaturated, so it reads as stone instead of orange paint.

## 16 Dec 2026: rock relief on cliffs and stage walls (art pass 3)
- `MapKit.add_rock_relief(mat)` builds a normal map once from the desert rock texture (`Image.bump_map_to_normal_map`) and adds it to the canyon wall and every stage block, so rock catches the sun. `MapKit.rock_material` also pulls tints towards dusty sandstone so walls are less neon.

## 16 Dec 2026: desert plants on the open ground (art pass 2)
- `Forest._place_desert_plants` scatters about 1,100 cacti, dry plants, logs and stumps (Kenney Nature Kit, CC0, `assets/nature/kenney_nature_kit/`) on the open valley floor where the forest is thin. Tune with `DESERT_SPACING` and `DESERT_CHANCE`. `tools/art_shots.gd` also takes shots beside them.

## 16 Dec 2026: press E to pick things up, real backpack (same PR branch)
- Nothing is picked up by walking over it any more. `Interactor` (`scripts/systems/interactor.gd`, added by `Expedition.attach` and Base Camp) shows "E  Pick up ..." for the nearest interactable (group `interactables`: dropped items, rocks, guns, the backpack) and runs its `interact_tap` / `interact_hold`.
- The death bag is now the Saraskau hiking backpack (CC0, `assets/props/camping/`, recoloured teal, orange and yellow). E opens it as a panel in place of the stash column of the inventory screen (`InventoryScreen.open_container`): right-click an item (short load bar), left-click for Take / To belt / To pouch / To pack / Take some, or drag. Hold E (outside or inside the panel) takes everything that fits (`Inventory.receive`: weapons to the belt, the rest to the pack). What doesn't fit stays in the bag; an empty bag disappears.
- The panel takes any `{id, count}` list, so chests can reuse it later.
- Tests: new `tests/interact_test.gd`; `inventory_test`, `loop_test`, `tutorial_test`, `combat_test` now press E. Tutorial text says "press E".

## 16 Dec 2026: roaming traders on the open map
- Five traders and four resting climbers now stand in camps across the 1 km map (valley, Lower Shelf, Middle Terraces, High Camp). E talks: traders open a sell window, campers give tips. Prompt line on the HUD (`Hud.world_prompt`).
- Traders buy from your pack for Loose Bolts at 60% of value (+5/10/15% per level up, +20% for what they collect). The cash lands **in the pack**, so going down drops it with everything else; the new "Tuck Bolts in pouch" button (`Inventory.secure_bolts`) moves it to the safe chalk pouch. Extracting pays out pack cash and pouch cash to the wallet.
- New `Inventory.sell_to_trader`, `scripts/traders/` (`WorldTraders`, `WorldTrader`, `TraderDesk`, `TraderScreen`), "Roaming traders" tuning group, `CampNpc.tag_range`. New `tests/trader_test.gd`.
- See docs/systems.md, "Roaming traders".

## 16 Dec 2026: real ground texture for the open world (art pass 1)
- The open-world ground was one blurry rock texture tinted flat orange. New `assets/terrain/terrain.gdshader` blends the CC0 red earth texture and normal map (flat ground, two scales so the tiling hides) with the desert rock texture (steep slopes), both in world space. Vertex colours from `WorldTerrain._ground_color` now only tint it (`tint_strength`).
- Moved `arid_red_earth` from `assets_incoming/` to `assets/terrain/`. Shader knobs: `brightness`, `ground_warmth`, `tint_strength`.
- New `tools/art_shots.gd` takes screenshots at the start and each stage (needs a display, see the header).

## 16 Dec 2026: deeper pitons and quests
- Pitons: X next to your own piton pulls it back out (4 grip) and returns it; hammering and the catch make sounds (`climbing_iceaxe_impact_rock`, `climbing_rope_tension`); the flash shows how many pitons are left. New tuning `piton_reach`.
- Quests: new "event" type with a saved counter and `Quests.report_event`. Four new quests: Anchor Point, Saved by the Peg, Go Back for It, Race Day. Rewards can include items (shown in the dialogue). Covered in `tests/loop_test.gd` and `tests/piton_test.gd`.

## 16 Dec 2026: loading screens between scenes
- New autoload `Loading` (`scripts/ui/loading_screen.gd`, class `LoadingScreen`). `LoadingScreen.go_to(get_tree(), path)` loads the next scene on a background thread (`ResourceLoader.load_threaded_request`) behind artwork, the VERTEX logo, a progress bar and a rotating tip. It stays up at least `loading_min_seconds` (new "Loading screen" tuning group, 1.6 s) so the tip can be read, then fades out once the new scene has built.
- Used for menu Start, the van to the canyon (Orange's `Loading Screen_Basecamp_to_World.png`), B in the canyon (the extraction picture `Loading Screen_Extraction.png` after a successful extraction, a random one if you leave early), tutorial to Base Camp, pause-menu ride back and Replay Tutorial. Tent doors use a short hop (0.4 s).
- Artwork: drop any png/jpg/webp into `Vertex loading screens/` and it joins the random pool (artwork only, no text or bars). Files with "logo" in the name and the two named pictures are never picked at random. Tips are the `TIPS` list in `loading_screen.gd`.
- The menu's own progress bar is gone; it uses this screen. New `tests/loading_test.gd`; the tutorial, ui and base camp tests wait for the screen.

## 16 Dec 2026: quick inventory (P4-1, P4-2, P4-3)
- Left-click an item in the inventory opens a menu: Use, To belt / pouch / pack / stash, Split, Drop. Split has a slider and sends that many to another container, a new stack in the same one, or the ground (`Inventory.move_amount`, `split_stack`).
- Right-click sends a stack where it belongs after a short load bar (`Inventory.quick_target`, `quick_move`; guns and tools go to the belt, stash and pack swap). Never moves the ice axe; works only when the stash is reachable.
- Consumables are hold-to-use: tapping a belt number, Q or H only hints; holding fills a bar in the middle of the screen (`scripts/systems/use_hold.gd`), letting go cancels. Times in the Inventory tuning group.
- Tests: `inventory_test` (quick move, split, hold) and `systems_test` updated.

## 16 Dec 2026: crumbling holds make a sound
- A loose hold giving way plays `Audio.rock_break_at` (a crack and a clatter, positioned at the hold).

## 16 Dec 2026: the tower race (same PR branch)
- The Extraction Tower now has a rival that races you up it (`CombatWorld.race_bot`, climbs at `race_rival_speed` 0.7). Topping out before it pays `race_bonus_bolts` (100) on extraction; if it got there first there is no bonus. Covered in `tests/loop_test.gd`; `combat_test` expects one more rival.

## 16 Dec 2026: quests are saved (same PR branch)
- Quest progress is written to `user://quests.cfg` (through a temp file) every time a quest changes and read at start, so finished quests stay finished and rewards can't be collected again after a restart. Headless test runs use their own file. Fixes KNOWN_ISSUES 7. Covered in `tests/loop_test.gd`.

## 16 Dec 2026: piton checkpoints (same PR branch)
- X on a wall hammers in a piton (grip cost, one Pitons item). A slip at zero grip is caught by the highest piton below you: you hang there with 35 grip instead of falling. More than 14 m above it, the piton rips out. Pitons are now tier 1 (buy them at Juniper's, no learning bench needed). New `Pitons` tuning group, `scripts/piton.gd`, `tests/piton_test.gd`.
- Inspired by Jusant and PEAK (`loop-research/climbing-games.md`).

## 16 Dec 2026: death bag and starter kit (loop, same PR branch)
- Going down now drops your pack as a bag with a tall amber beam where you fell (`scripts/systems/death_bag.gd`). It survives pressing `/` to try again; walk onto it to take the items back (what doesn't fit stays in the bag). Going down again with a loaded pack replaces it, so the old one is gone for good. Quitting the game also forgets it (not saved yet).
- A retry after going down starts with a small starter kit (chalk, energy bar, bandage) once, only if the pack came back near empty (`Inventory.RETRY_KIT`). One kit per canyon trip: dying again before you extract or reach Base Camp gives no second kit (stops kit farming). The tutorial drops no bag.
- Leaving with B drops no bag and gives no kit.
- New `tests/loop_test.gd`. Fixes KNOWN_ISSUES 5 and 6.
- Research behind it: `loop-research/extraction-loops.md` (Hunt, Tarkov, Dark Souls bloodstain).

## 16 Dec 2026: climbing difficulty pass (PR 1 of plan C)
- Why: Orange playtested the Windows build, found climbing too easy and the loop loose. Diagnosis: grip never ran out (rest ledge every 8 m refilled 35/s, hanging on jugs refilled 8/s, holds 0.34 to 0.5 m apart).
- Tuning: `climb_drain_per_sec` 8 to 9, `jug_rest_per_sec` 8 to 3, `ledge_recover_per_sec` 35 to 25.
- Routes: hand holds sparser per grade (0.38 / 0.5 / 0.58 m), rest jugs come as a pair every 6 / 9 / 12 m instead of one jug every 6 m.
- New: yellow loose holds (`Hold.Type.LOOSE`, group "Loose holds" in Tuning). They crumble about 1.1 s after a hand takes them, cost 10 grip, and grow back after 30 s. 8% of hand holds on grade 2 routes, 16% on grade 3.
- New test `tests/climb_economy_test.gd`: a steady bot tops every wall, the hardest walls use most of the grip, and loose holds crumble and regrow. Steady-bot lowest grip: Extraction Tower 19 (was 29), High Wall 14 (was 16), Summit Headwall 18 (was 32).
- Caves: the Dark Pitch face was 8 m wide, which made its route wander twice as steeply, so the steady bot ran out of grip; it is 4 m wide now with rest ledges every 6 m.
- Research reports behind the plan: `loop-research/` in the project files.

## 16 Dec 2026: logo placement fixes (Orange's playtest)
- Truck: the logo was floating 0.3 m off the side (the bed side is not where the model's bounding box says). Measured the door skin with rays (flat at 1.14 m out) and put the logo on both cab doors, 0.7 m, mid-truck.
- Getting Started: the painted wall panel is now a wooden notice board (posts, frame, little roof) with the logo on it, standing in front of the wall beside the route.

## 16 Dec 2026: VERTEX logo around the game
- New `VertexLogo` helper (`scripts/branding/vertex_logo.gd`) and `assets/branding/vertex_logo_cutout.png` (Orange's logo with the dark background removed so it can sit on surfaces; the original `vertex_logo.png` is kept). Rule: the logo only goes on a real surface, never floating.
- Main menu: logo beside the VERTEX title; it stays up on the loading screen (only the buttons give way to the loading bar).
- Base Camp: logo on both sides of the Canyon Shuttle's bed, painted on the back of the route board, and on the right-hand slope of every A-frame tent.
- Every climbing route (`ClimbFace`, so all stages): a small steel plate with the logo bolted beside the start tape. Getting Started: a notice board with the logo beside the practice route, and the logo on the van's rear doors.
- Fix: the Base Camp shuttle truck floated 0.57 m above the road (`TRUCK_LIFT` 0.3 was applied on top of a model whose origin is already at the tyres). Now 0, checked by the new test.
- New `tests/branding_test.gd` (menu logo, truck on ground, logo counts and heights). Base Camp and tent tests pass on this branch.

## 16 Dec 2026: game icon and version 0.1.0
- New icon (`icon.png`, `icon.ico`) cropped from Orange's `Vertex_logo.png` (orange mountain with an ice axe); replaces `icon.svg`. The exe now carries it, plus version 0.1.0.0, product name and description (`export_presets.cfg`, `modify_resources=true`, done with rcedit under wine in the cloud; on Windows set Editor Settings > Export > Windows > rcedit).
- Version lives in `project.godot` (`config/version="0.1.0"`); the main menu shows "v0.1.0 prototype" bottom right. Bump it there for each build.
- `tutorial_test` checks the menu version label. Exe resources checked with pefile (icon, version strings present). Not checked: how the icon looks in Windows Explorer or the taskbar.

## 16 Dec 2026: Windows export preset (P6-1)
- Added `export_presets.cfg`: "Windows Desktop", x86_64, release, PCK embedded in one `VERTEX.exe` (output `build/windows/`, git-ignored). Excludes tests, tools, docs, markdown, `.bat` and `.uid` files. No engine upgrade, no plugins.
- Debug panel Save button explains itself instead of failing when run from a build (`res://` is read-only there).
- Tested in the cloud with Godot 4.8 templates: export succeeds with no errors (exe 222 MB, pack 117 MB); the same pack loaded with `--main-pack` runs boot, menu, Base Camp, canyon, Getting Started and tent scenes headless with no script or resource errors. Orange then launched the exe on the Windows laptop and playtested it: it went well. Not checked in detail: audio and frame rate in the build, exe icon (needs rcedit/Windows).

## 16 Dec 2026: master plan audit
- Added `VERTEX_MASTER_DEVELOPMENT_PLAN.md`, `PROJECT_CONTEXT.md`, `VERTEX_DEVELOPMENT_AUDIT.md`, `DEVELOPMENT_STATUS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `KNOWN_ISSUES.md` and this file.
- No code changed. Audit ran all 11 tests: 10 pass, `tutorial_test` fails.

- Same day, merged separately (not part of this PR): PR 25 tutorial follows the new combat controls and its test passes; PR 26 restart moves from R to `/`, tuning panel opens with F1, backtick or Tab, Sonniss WAVs re-encoded to 16-bit PCM; `update_vertex.bat` added.
- Docs updated to match; after the merge, tutorial, audio and ui tests re-run and pass.

Earlier history is in git (`git log`) and in the PR list of ORANGElemoen/send-it.

## 16 Dec polish
- Profile saves are atomic with a .bak fallback; corrupt files are kept as .corrupt; slots without a count load as 1.
- Climber standable check reuses one shape query (less garbage per frame).
- README controls and CLAUDE.md corrected; win panel no longer mentions a van; orphan _tower.gd.uid removed.
- Terrain LOD: chunks without cave holes draw a half-resolution mesh beyond 300 m (about a quarter of the triangles); collision unchanged.
- Loading into the world: the world is built in slices behind the loading screen; the bar shows real progress (first quarter reading the scene, rest the build) and the screen waits until the world is ready. Longest single freeze went from about 5 s to about 1.3 s on a slow CPU.
- Forest is built in slices behind the loading screen too: longest build slice 930 ms to about 320 ms here. The first frame (instantiating the scene, Canyon and MapStages _ready, about 1.4 s here) is still one block.
- Start wall (Canyon) and map stages also build a frame at a time behind the loading screen (first-frame block 1.4 s to 0.8 s here); the loading screen waits for main.gd to finish wiring.
- Tests can no longer touch real saves: SavePaths.resolve gives headless runs user://test_* copies of every save file (profile, settings, audio, map, records, learning, progress).
- Falling through the floor after the van trip (Orange, 16 Dec): not reproduced here. Hardening: the old floor stays until a ray proves the terrain collision is live; main.gd rescues a player who drops below y -60 to the last solid ground; two-trip no-falling test in loading_test.
- World load floor swap is now strictly ground-verified: a ray must hit the terrain's own Collision_x_z chunk at the player (old floor excluded) before the old floor is retired; no timeout fallback. If it takes long the loading screen lifts after ~4 s of physics and the old floor stays, a watcher keeps retrying and rebuilds the nearby chunk collision, and a WARNING with OS, Godot version, physics engine and chunk details is logged. loading_test asserts terrain.collision_verified.

## Roaming rivals, loot containers, race challenge
- Fixed: rivals at the walls were created before the map finished building, so only the start wall had one.
- New: roaming rivals that loot, arm themselves and attack (docs/rivals.md).
- New: chests, supply crates and abandoned backpacks with guns, ammo, flares and loot (E to open, hold E to take all).
- New: challenge a waiting rival to a race (E), with a countdown, a Bolts prize and the "Prove It" quest.
- Ground (old endless floor) is never moved in the editor (saving the scene used to keep it retired at y -300) and is reset to y 0, visible, at the start of every runtime build, so an already-saved scene still has a floor. The ground proof ray skips props and other scenes' floors.
