# VERTEX (working title)

**Climb · Loot · Extract.** A stylized 3D rock-climbing extraction game set in a warm
sandstone canyon. Loot gear and valuables, climb dangerous routes, and send the extraction
route before rival climbers do.

Status: **prototype**. Start in **Base Camp**, the safe hub: talk to people, take quests,
trade and gamble, then ride the van to one open canyon with five places to visit on foot, loot
to grab, rivals to race and fight, and a 30 m tower to climb to extract.
Design: [`docs/gdd.md`](docs/gdd.md). Pitch: [`docs/pitch.md`](docs/pitch.md).

## Play it
1. Install [Godot 4.8](https://godotengine.org/download) (the standard version, not .NET).
2. Open Godot, click **Import**, pick this folder's `project.godot`, then **Import & Edit**.
3. Press **F5** (or the play button top right). The mouse is captured; Esc pauses and opens the menu (Resume, Settings, Return to Base Camp, Quit).

## Base Camp
| Action | Control |
|---|---|
| Talk to someone | Walk up to them, press E |
| Pick an answer | Click it, or press its number (1, 2, 3...) |
| Stop talking | Esc |
| Ride to the canyon | Talk to Dusty by the van, pick "Let's go" |
| Ride back to camp | B (extract first, or you lose your loot) |

## Controls on the ground
| Action | Control |
|---|---|
| Move | WASD |
| Sprint / walk slowly | Shift / Ctrl |
| Jump / crouch | Space / C |
| Look around | Mouse |
| Start climbing | Run or jump at a wall |
| Pull up onto a ledge | Jump at it |

## Controls on the wall
| Action | Control |
|---|---|
| Climb | WASD |
| Leap | Space + a direction (the hold you'd go for glows) |
| Jump off backwards | S + Space |
| Let go | C |
| Catch a wall while falling | Steer towards it |
| Look around | Mouse |
| New run / tuning panel / pause menu | / / F1 (or `) / Esc |

## Weapons
| Action | Control |
|---|---|
| Use the item in hand (axe swing, shoot) | Left click |
| Aim the flare pistol | Right click |
| Throw a rock | F or G |
| Swing the ice axe | V |
| Reload | R |

## Run and inventory
| Action | Control |
|---|---|
| Talk (Base Camp) | E |
| Inventory: pack, pouch, stash | I |
| Quick chalk / quick heal | Q / H |
| Ride back to camp after extracting | B |

## How climbing works
- Hands and feet find holds by themselves. You choose the way up.
- The **grip ring** beside the character drains while you climb, slowly on good holds and
  fast on bare rock. Leaping costs extra. At zero you slip off.
- Stand on a ledge to recover quickly, or hang still on two big teal holds to recover slowly.
- Climb or walk close to loot to take it. It adds weight, and weight drains grip faster.

| Hold | Colour | Notes |
|---|---|---|
| Jug | Teal | Big, drains slowly |
| Edge | Pale grey | Normal |
| Crimp | Pink-red | Tiny, drains fast |
| Sloper | Purple | Round, drains fairly fast |
| Foot chip | Dark grey | Feet only |

## Tuning
Press F1 in game for live sliders on every feel number. "Save to tuning.tres" writes them
back to `tuning/tuning.tres` when you run from the editor. "Infinite grip" is handy for
testing routes (those runs don't count as a best time).

## Credits and licences
All third-party art, models and sounds are CC0, MIT-style or royalty-free, with sources listed in
[`CREDITS.md`](CREDITS.md). The generated audio library (ElevenLabs sounds, Suno music) has
its terms noted there too; check them before any commercial release.

## Tests
Each suite in `tests/` is a headless script that prints `... PASSED` when it succeeds.
```
godot --headless --import --path .                          # first run, and after adding files
tools/run_tests.sh                                          # every suite, with a pass/fail list
tools/run_tests.sh godot combat                             # only suites whose name contains "combat"
godot --headless --path . --script res://tests/smoke_test.gd   # a single suite
```
The full run takes several minutes; `smoke_test.gd` alone is about three.

## More docs
[`docs/gdd.md`](docs/gdd.md) design, [`ROADMAP.md`](ROADMAP.md) plan,
[`DEVELOPMENT_STATUS.md`](DEVELOPMENT_STATUS.md) what works,
[`KNOWN_ISSUES.md`](KNOWN_ISSUES.md) bugs, [`CHANGELOG.md`](CHANGELOG.md) history,
[`CLAUDE.md`](CLAUDE.md) notes for the AI builder.
