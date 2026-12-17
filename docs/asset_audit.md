# Asset audit (17 Dec 2026)

Scope: audio files, tents and camp props, item models, export size. Checked on `claude/project-thread-h03dyl` at `f57bd4a`,
Godot 4.8, software-rendered screenshots, `ffmpeg volumedetect` for sound levels. Style guide and global shaders belong to another thread;
this pass does not touch them.

## Fixed in this PR
| Area | Finding | Fix |
|---|---|---|
| Sound levels | Active loudness of the Vertex audio library ran from -8 dB (countdown) to -74 dB (birds 02). Grip, pull-up, loot pickup, chalk and footsteps sat at -36 to -47 dB, then the code TRIM table lowered several of them further. Camp ambience 02 (-61) and birds 02 (-74) were effectively silent whenever picked. | `tools/level_audio.sh` raised 25 files to a floor of -32 dB (-34 dB for beds), capped so the peak stays at -1 dB or lower. Louder files untouched. TRIM table untouched, so Orange can still tune each sound in one place. Re-run the script after adding sounds. |
| Abandoned Camp tents | All four Saraskau tents were the same flat hot red. | `MapKit.camp_prop` takes an optional tint; the camp now uses the four canvas colours. |
| Export size | `export_filter="all_resources"` packed KayKit Adventurers and Quaternius outfits (36 MB, not referenced anywhere). | Both folders excluded from the Windows export. |

## Fixed in pass 2 (after the style guide, `docs/art_style.md`)
| Area | Finding | Fix |
|---|---|---|
| Bushes | `Bush_Common` used the pack's hot crimson leaf texture; the guide wants warm-leaning greens. | `Leaves_Bush_Green.png` is a green recolour of that texture and `Bush_Common.gltf` points at it. Red trees (TwistedTree) are untouched. |
| Tutorial range | A bronze, medieval-looking pickaxe lay on the weapon rack. | Now the same ice axe model as the one in your hand (`LootModel.build`). |

## Findings not fixed (need a decision or belong to another thread)
1. **`Vertex_audio_library/` source** (answered by Orange, 17 Dec): the player and ambient sounds were generated with ElevenLabs and the music with Suno. Recorded in CREDITS.md. Still to check: that Orange's ElevenLabs and Suno plan terms allow commercial use if the game goes on Steam (Suno free-tier output is generally non-commercial). The loading screens' source is still unrecorded.
2. ~~Red bush~~ fixed in pass 2. The red TwistedTree trees remain; the guide calls red hostile, so decide if they stay.
3. ~~Canyon wall rock pattern~~ handled by the new VERTEX rock shader (style guide thread).
4. **Medieval leftovers**: Cauldron (Abandoned Camp, reads as a camp pot), WeaponStand (plain wood rack), Dummy (training target). Kept. The item models and Base Camp props already read modern and consistent; these are the stragglers.
5. **Air-padded sounds**: library one-shots are all 3.00 s long with silent tails (footsteps loop 30 s). Harmless, but trimming would save memory and cut overlapping players.
6. **Unused catalogued sounds**: five entries in `audio_catalog.gd` are never played (see KNOWN_ISSUES 17).
7. Item models (`items/item-models-sheet.png`) are the strongest, most consistent art in the game: flat colour, the teal, orange and yellow palette. They are the reference for how the other props should look.

## Before and after
`asset-audit/before/w_2.png` and `asset-audit/after/w_2.png` (Abandoned Camp). Tests: audio, ui and smoke pass.
