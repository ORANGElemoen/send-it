# World and art audit (17 Dec 2026)

Scope: the open world (1 km map, stages, caves, road tunnels), Base Camp, the tent and the tutorial.
Checked on `claude/project-thread-h03dyl` at `1357d3a`, Godot 4.8, headless plus software-rendered screenshots.
Screenshots and the raw report are in the project files folder under `world-audit/`.

## How it was checked
`tests/prop_ground_test.gd` loads each world scene, then for every small mesh casts a ray down from its lowest point and
measures the gap to the surface below (floating if above 0.35 m, buried if the ground is above it). Forest instances are
checked against `WorldTerrain.height_at`. A prop resting against something solid (a rock buttress on a tower) counts as supported.
The full report is written to `user://prop_audit.txt`. Only the open world (`main.tscn`) can fail the test; the other scenes are listed.

## Findings
| # | Area | Finding | Status |
|---|---|---|---|
| 1 | Forest (about 15k trees, boulders, ferns, grass, cacti, logs) | Clean: nothing floats or is buried (largest gap 0.4 m on a slope). | OK |
| 2 | Map stages | Pebbles, grass, bushes, dead trees and boulders scattered past the flat pad edge assumed flat ground, so on slopes they floated, were buried, or hung over a cliff edge (Abandoned Camp had a dead tree standing on a boulder over the drop). | FIXED: scattered dressing now follows the terrain and is removed on ground too steep to stand on (`MapStage.settle`). |
| 3 | Caves | Ground dressing was scattered in a 45 m circle round each cave mouth, which sits inside the ridge: about 400 pebbles and grass tufts hung in rock or over the mouth. | FIXED: caves skip the generic dressing and lay their own rubble on their floors. |
| 4 | Lost gear camps | Fire ring, log and tents sat at a fixed height on slopes (up to 0.8 m hovering). | FIXED: every model drops onto the ground under itself. |
| 5 | Start wall pillars, tower and spire buttress rocks | Hand-stacked rocks leaning on walls. Intended, they rest on or against solid geometry. | OK (test allows supported props) |
| 6 | Tutorial van, Base Camp truck | Reported 0.6 to 0.8 m above the ground in the test. Wheels or body offsets, not rocks. The shuttle thread owns trucks, so it is only noted. | NOTED |
| 7 | Missing resources | No missing `res://` files referenced from scripts or scenes; no errors loading models or textures in any scene. | OK |
| 8 | Plain/untextured materials | Only Kenney tent and cairn models (lost gear) use a flat material; they read as intended in game. | OK |
| 9 | Remaining visual issue | A long thin flat sliver of rock crosses the start crag (visible from the start wall, see report). Probably a crag or old Canyon cliff-ring triangle. Not fixed yet. | OPEN |

Sounds were not part of this pass (the audio thread owns them).

## Re-running
`godot --headless --path . --script res://tests/prop_ground_test.gd` must print `PROP GROUND TEST PASSED`.
Screenshots: `xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/cam_shots.gd -- <dir> tag:cx,cy,cz:tx,ty,tz`.
