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
- **Move:** WASD along the wall. Hands and feet step by themselves to the best hold near where
  they want to be (`hold_magnet`), or smear on bare rock.
- **Leap:** Space plus a direction, up to `leap_distance`, aimed at a hold if there is one that
  way (it glows). Costs `leap_cost` grip. S + Space springs off backwards.
- **Let go:** C. Steering at a wall while falling catches it, for grip (`catch_cost`).
- **Pull up:** onto ledges and over the top, from the wall or from a jump on the ground.
- **Grip:** one shared meter. Moving drains `climb_drain_per_sec` x hold multiplier x weight
  factor; hanging still drains `hang_drain_share` of that. At zero you slip.
- **Rest:** standing anywhere recovers quickly; hanging still on two jugs recovers slowly.

| Under the hand | Drain x | Notes |
|---|---|---|
| Jug (teal) | 0.45 | Rest hold |
| Edge (pale grey) | 1.0 | Default |
| Sloper (purple) | 1.4 | Will get worse in weather [Suggestion] |
| Crimp (pink-red) | 1.8 | Fast direct lines |
| Bare rock | 2.6 | Go anywhere, but not for long |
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
- Pack 12 slots, pouch 2 slots (max 2 kg each), stash 60 slots at Base Camp.
- Pack weight = climber's carried weight (grip drain), also drains stamina; 18 kg+ = no sprint.
- Health 100: hard landings hurt, ground combat calls `Vitals.damage()`. Injured under 30%.
- Stamina 100: sprint, jump, climbing drain it. Grip and stamina are separate (Orange, 15 Dec).
- Consumables: chalk (Q, +35 grip), bandage / first aid (H), energy bar, water. I = inventory.
- 5-slot belt = hotbar at the bottom (keys 1-5, mouse wheel): ice axe, rocks, flare pistol,
  chalk, bandage to start. HUD: compass at the top, health and stamina bottom-right, grip ring
  on the right edge. Details in `docs/systems.md`.
- Test wall has a "Cash tin" (150 Bolts) low on the left.

## 5. Rivals and PvP [Brief]
Players can fight, ambush, steal, sabotage, bluff and ally, but climbing must not become griefing.
- [Suggestion] Prototype has **AI rivals only**: 2 or 3 climbers using the same four-limb rules
  with a simple planner, racing for the same caches and the extraction route.
- **Combat: Option B chosen by Orange (15 Dec 2026)**, full design in `docs/combat.md`.
  Guns only from a planted stance (ground, ledges), climbing gear on the wall. On the wall
  hits drain grip instead of health; the fall is the danger.
- [Built] Combat in the main world: thrown rocks (left mouse), ice axe (right mouse) that also
  shoves a climber, flare pistol (F) from a planted stance. The ice axe is a visible 3D tool:
  on your back, in your hand when equipped from the hotbar, with a real swing animation, freeze
  frame, camera shake, flinch, sparks, damage numbers and sounds. An AI rival waits at each wall except
  the extraction, races you up it and throws telegraphed rocks when you're below.
- [Suggestion] Fairness rules for later PvP: no instant kills on a wall, sabotage only on gear
  (ropes, anchors) with a visible warning, and a grace window after a fall.

## 6. Extraction and loss [Brief]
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
  medium V4, hard V6.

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
  finished or skipped it (hold Enter) goes to Base Camp. Saved in `user://progress.cfg`.
  Base Camp's pause menu has Replay Tutorial.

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

## 7. World [Brief]
Sandstone walls and spires, ravines, arches, caves, abandoned climbing camps, cliffside bridges,
old lifts, lookout posts, summit platforms. Open and interconnected, with visible landmarks.
- [Built] One open world: every stage is reachable on foot from the start with no loading or
  cutscenes (the smoke test walks it). Floating icons (the same as on the compass) show the way and the distance.
- [Suggestion] Prototype world: one compact canyon (about 150 m across) with three walls of
  rising difficulty and one extraction tower, not an open world.
- [Built] **Map stages** (`scenes/map/`, one scene per stage, placed in `map_stages.tscn`):
  | Key | Stage | What it is |
  |---|---|---|
  | 1 | Abandoned Camp | Old climbers' camp (not the Base Camp hub): tents, campfire, crates to hop up to a lookout deck. Most loot spots, all low tier. |
  | 2 | Boulder Field | Jumping line over rock pillars up to Lookout Rock (3.7 m); a riskier sprint-jump line to a rare loot spot. |
  | 3 | Practice Slab | Easy wall, 9 m, rest ledge halfway. Walking ramp to the top. |
  | 4 | Red Spire | Medium wall, 17 m stepped spire, rest ledges at 5.5 and 11.5 m. Ramp at the back to the 6 m shoulder. |
  | 5 | Extraction Tower | Hard wall, 30 m, rest ledges every 8 m, landing pad and orange smoke beacon on top. Standing on top ends the run (extraction). |
  Ctrl + 1-5 teleport there for testing (plain 1-5 are the hotbar), Ctrl + 6 to the tower summit (doesn't count as extracting), 0 back
  to the start. No signs or banners: the compass names the place you face. Every rock is climbable with the new
  climbing; posts, poles and tents are in `no_climb`. Each route is a `ClimbFace`
  (group `climb_faces`: grade, height, extraction flag) that fills itself with holds by grade:
  easy = close jugs and edges, medium = edges with some crimps and slopers, hard = far-apart
  crimps and slopers with a rest jug every 6 m. Rest ledges sit on the route line. Only the top
  of the Extraction Tower extracts. Loot positions are `Marker3D`s in group `loot_spots` with a
  `tier` (1-3); `MapKit.LOOT` says which items each tier holds.
- [Suggestion] Stage placement makes a loop: start wall in the middle, easy and medium walls to
  the sides, loot-rich but flat areas behind, extraction tower at the far end so you have to cross
  the map with your pack.

## 8. Art direction [Brief]
- [Built] The whole map is one flat floor that runs out past the haze, closed off by a ring of
  giant terraced cliffs about 110 m out (no invisible edge). `cliff_radius` and `cliff_height`
  are on the Canyon node.
- [Built] Canyon dressed with a subset of Quaternius' Stylized Nature MegaKit (CC0): boulders
  framing the wall and canyon sides, distant mesas, dead and twisted trees, grass, plants and a
  path of stones; the wall uses the kit's desert rock texture.
Stylized soft-shaded 3D (not realistic, not strictly low-poly). Sandstone orange, rust, coral,
peach, dusty pink; pastel blue, lavender and pale pink skies; vivid orange accents for gear, UI
and route markers; golden-hour light. Compact stylized climbers with colourful backpacks.
- [Built] Placeholder primitives in that palette; distant mesas; warm sky and haze.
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
