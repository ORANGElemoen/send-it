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
- **Four limbs, one button each:** left mouse = left hand, right mouse = right hand, Q = left
  foot, E = right foot. Hold the button to lift that limb, steer it with the mouse, release over
  a hold to grab. Only one limb moves at a time. *(Original control scheme; genre-typical, not
  copied from any specific game.)*
- **Body placement:** the body settles between attached limbs. With feet on, legs hold the body
  up and hands only steady it (`hand_pull_with_feet`); with no feet on, you hang from your hands.
  Every attached limb must stay within reach (`arm_length` 0.66 m, `leg_length` 0.88 m), so to go
  higher you step your feet up, then reach. Over-stretched feet slip off.
- **Reach feedback:** a disc shows the lifted limb's reach; the target marker is green over a
  grabbable hold, red otherwise; the target hold glows.
- **Precision:** each hold type has a snap radius (`snap_radius` x type scale). Jugs are
  forgiving, crimps need a precise release.
- **Grip per hand:** each hand has 100 grip. A loaded hand drains
  `hang_drain_per_sec` x hold multiplier x weight factor x (1 - `foot_support` per foot on) / hands on.
  A free hand recovers (`free_hand_recover_per_sec`), so you shake out by hanging off one arm on a
  good hold. Standing on a ledge recovers both. Each grab costs `grab_cost`.

| Hold | Drain x | Snap x | Notes |
|---|---|---|---|
| Jug (teal) | 0.45 | 1.4 | Rest hold |
| Edge (pale grey) | 1.0 | 1.0 | Default |
| Crimp (pink-red) | 1.8 | 0.6 | Fast direct lines |
| Sloper (purple) | 1.4 | 1.0 | Will get worse in weather [Suggestion] |
| Foot chip (dark grey) | n/a | 0.9 | Feet only |

- **Failure:** a hand at 0 grip slips. Lifting your last hand with no feet on a ledge means
  falling. While falling, hold a hand button to catch a hold near your hand (`catch_cost`).
  Falls over `hard_landing_m` stun you.
- **Weight:** each kg adds `weight_drain_per_kg` (4%) to hand load. Backpack grows with weight.
- **Ledges** are rest spots: stand, walk (A/D), recover. One-way: you climb past them.

**Next climbing features** [Suggestion]: rope and anchors (a clip point every few metres
limits fall distance and loot loss); chalk as a consumable that refills one hand; overhangs
where feet cut loose unless you hold a key; dynamic moves (jump to a hold) on a separate button.

## 3b. Moving on the ground [Built]
- Third-person character using the Quaternius Universal Animation Library mannequin (CC0):
  idle, walk, jog, sprint, crouch, jump. WASD relative to the camera, Shift sprint, Ctrl walk,
  C crouch, Space jump, free mouse orbit camera that avoids clipping into rock.
- **Handoff:** within `climb_start_distance` of the wall, F or a click starts climbing; the
  climber appears standing at the foot of the wall. Standing on the ground with no hands on,
  F or S steps off and you walk again.
- [Built] The same mannequin climbs: `TwoBoneIK3D` pulls its hands and feet to the climber's
  limb positions, elbows and knees bend away from the wall. Shoulder and hip positions and
  `arm_length` (0.66 m) were matched to the mannequin's skeleton.
- [Suggestion] Next for the body: lean the hips into the wall when feet are high, turn the head
  toward the moving limb, and hand-grip poses on holds.

## 4. Gear and loot [Brief, prototype scope marked]
Practical items (chalk, shoes, rope, pitons, ice tools, gloves, stamina food) and valuables.
Better gear should widen options, not make new players helpless.
- [Built] Three loot boxes on spurs off the main line: Energy bars 2 kg, Lost camera 4 kg, Old ice axe 6 kg.
- [Suggestion] First gear set for the prototype: **Chalk** (refill one hand's grip, 3 uses),
  **Climbing shoes** (bigger foot snap radius), **Rope + 3 pitons** (place an anchor; a fall stops
  at the last anchor). Valuables are only worth money.

## 5. Rivals and PvP [Brief]
Players can fight, ambush, steal, sabotage, bluff and ally, but climbing must not become griefing.
- [Suggestion] Prototype has **AI rivals only**: 2 or 3 climbers using the same four-limb rules
  with a simple planner, racing for the same caches and the extraction route.
- [Suggestion] First interaction: a rival on a hold you need blocks it, and you can knock loose
  rock down onto climbers below. No guns until climbing is proven fun.
- [Suggestion] Fairness rules for later PvP: no instant kills on a wall, sabotage only on gear
  (ropes, anchors) with a visible warning, and a grace window after a fall.

## 6. Extraction and loss [Brief]
- [Built] Reaching the summit flag ends the run and records time, weight and value.
- [Suggestion] Extraction route = the hardest climb on the map, with a timed pickup at the top.
  Falling to the ground loses everything in the pack but keeps a small chest pouch.

## 7. World [Brief]
Sandstone walls and spires, ravines, arches, caves, abandoned climbing camps, cliffside bridges,
old lifts, lookout posts, summit platforms. Open and interconnected, with visible landmarks.
- [Suggestion] Prototype world: one compact canyon (about 150 m across) with three walls of
  rising difficulty and one extraction tower, not an open world.
- [Built] **Map stages** (`scenes/map/`, one scene per stage, placed in `map_stages.tscn`):
  | Key | Stage | What it is |
  |---|---|---|
  | 1 | Old Base Camp | Abandoned camp: tents, campfire, crates to hop up to a lookout deck. Most loot spots, all low tier. |
  | 2 | Boulder Field | Jumping line over rock pillars up to Lookout Rock (3.7 m); a riskier sprint-jump line to a rare loot spot. |
  | 3 | Practice Slab | Easy wall, 9 m, rest ledge halfway. Walking ramp to the top. |
  | 4 | Red Spire | Medium wall, 17 m stepped spire. Ramp at the back to the 6 m shoulder; the rest is climbing only. |
  | 5 | Extraction Tower | Hard wall, 30 m, landing pad and orange smoke beacon on top. The only extraction route. |
  Keys 1-5 teleport there for testing, 6 to the tower summit, 0 back to the start. A banner names
  the stage as you walk in. Walls carry a `ClimbFace` marker (group `climb_faces`: grade, height,
  extraction flag, face plane = node's x/y, climber on +z) so the climbing system can put holds on
  them; loot positions are `Marker3D`s in group `loot_spots` with a `tier` (1-3). Neither is wired
  to climbing or loot pickup yet.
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
Camera mode; players per expedition; map structure; combat style; sabotage rules; death and
loot loss rules; fixed or rotating extraction routes; biomes beyond desert; progression type;
solo vs squads. Claude's leanings are noted as [Suggestion] above where relevant.
