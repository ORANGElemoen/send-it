# Credits and asset licences

| Asset | Author | Licence | Where | Used for |
|---|---|---|---|---|
| Universal Animation Library (Standard) | Quaternius | CC0 1.0 | [Godot Asset Store](https://store.godotengine.org/asset/quaternius/universal-animation-library/) | Player mannequin and ground animations (`assets/characters/universal_animation_library/`) |
| Stylized Nature MegaKit (Standard, a subset) | Quaternius | CC0 1.0 | [Godot Asset Store](https://store.godotengine.org/asset/quaternius/stylized-nature-megakit/) | Rocks, boulders, the forest (pines, common trees, ferns, grass, flowers, mushrooms), plants, path stones and the desert rock texture on the wall and terrain (`assets/nature/stylized_nature_megakit/`) |
| Fantasy Props MegaKit (Standard, a subset; textures downscaled to 1024 px) | Quaternius | CC0 1.0 | [Godot Asset Store](https://store.godotengine.org/asset/quaternius/fantasy-props-megakit/) | Base Camp props: market stalls, benches, barrels, crates, lanterns, torches, ropes, tools, coins, mugs, the cooking pot (`assets/props/fantasy_props_megakit/`) |
| Medieval Village MegaKit (Standard, a subset; textures downscaled to 1024 px) | Quaternius | CC0 1.0 | [Godot Asset Store](https://store.godotengine.org/asset/quaternius/medieval-village-megakit/) | Wooden fences along the Base Camp road (`assets/props/medieval_village_megakit/`) |
| VERTEX UI and item icons | Made for this project (hand-written SVG) | CC0 1.0 | this repo | HUD, hotbar, inventory and loot icons (`assets/ui/icons/`) |
| KayKit Adventurers 1.0 | Kay Lousberg | CC0 1.0 | [KayKit on GitHub](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) | Characters and weapons, not placed yet (`assets/third_party/kaykit_adventurers/`) |
| KayKit Dungeon Remastered 1.0 | Kay Lousberg | CC0 1.0 | [KayKit on GitHub](https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0) | Cave pieces, not placed yet (`assets/third_party/kaykit_dungeon_remastered/`) |
| KayKit Furniture Bits 1.0 | Kay Lousberg | CC0 1.0 | [KayKit on GitHub](https://github.com/KayKit-Game-Assets/KayKit-Furniture-Bits-1.0) | Furniture, not placed yet (`assets/third_party/kaykit_furniture_bits/`) |
| Ultimate Gun Pack | Quaternius | CC0 1.0 | [itch.io](https://quaternius.itch.io/50-lowpoly-guns) | Pistol and rifle used in the game (`assets/third_party/quaternius_lowpoly_guns/`, the rest not placed yet) |
| Modular Character Outfits - Fantasy (Standard; textures downscaled to 1024 px) | Quaternius | CC0 1.0 | [itch.io](https://quaternius.itch.io/modular-character-outfits-fantasy) | Outfits, not placed yet (`assets/third_party/quaternius_character_outfits/`) |

CC0 means no attribution is required, but we credit authors anyway.

## Sound and placeholder packs

| Asset | Author | Licence | Where | Used for |
|---|---|---|---|---|
| Starter Kit FPS (models and sounds only) | Kenney | Assets CC0 1.0 (kit code MIT, not included) | [Godot Asset Store](https://store.godotengine.org/asset/kenney/starter-kit-first-person-shooter/) | Placeholder guns and sounds (`assets/weapons/kenney_blasters/`) |
| Starter Kit Racing (models and sounds only) | Kenney; skid sound by Landeplage | Assets CC0 1.0 (kit code MIT, not included) | [Godot Asset Store](https://store.godotengine.org/asset/kenney/starter-kit-racing/) | Trucks, motorbike, engine sounds (`assets/vehicles/kenney_racing/`) |

The Fantasy Props and Medieval Village rows above also cover the extra models in
`docs/assets.md` (loot, camp and hut-building pieces).

- **Sonniss GDC 2026 Game Audio Bundle** (`assets/third_party/sonniss_gdc2026/`): carabiner foley (344 Audio), melee swing hit (David Dumais Audio), UI blips (Cinematic Sound Design, Epic Stock Media), cloth, velcro and light switch (InMotionAudio), page turns and bag (Cinematic Sound Design, Epic Stock Media), campfire loop (Epic Stock Media), chair creak (344 Audio). Sonniss royalty-free licence: free for commercial use, no attribution required.

- **The Free Firearm Sound Library** (`assets/third_party/free_firearm_library/`), by Ben Jaszczak, Brian Nelson, Kevin Heras and Matthew Nanney. CC0 1.0 as listed on [OpenGameArt](https://opengameart.org/content/the-free-firearm-sound-library) (the downloaded archive has no licence file). Pistol: 1911 and CD takes. Rifle: AK-47 takes. Trimmed to single shots, saturated for body; the `_far` files are our filtered versions, not distance recordings.
- Sonniss extras for guns: `bullet_hit_body` (344 Audio punch), `bullet_hit_rock` and `gun_dry_click` (Cinematic Sound Design, Epic Stock Media).

## OpenGameArt downloads (staged in `assets_incoming/opengameart/`, not used in the game yet)

| Asset | Author | Licence | Where |
|---|---|---|---|
| Nature Kit 2.1 | Kenney | CC0 1.0 | [OpenGameArt](https://opengameart.org/content/nature-kit) |
| Low Poly Camping Assets | Saraskau | CC0 1.0 | [OpenGameArt](https://opengameart.org/content/low-poly-camping-assets) (the backpack is used for the death bag: `assets/props/camping/`) |
| Cloudy Skyboxes (panorama set) | Screaming Brain Studios | CC0 1.0 | [OpenGameArt](https://opengameart.org/content/cloudy-skyboxes-0) |
| Moving Boulder | themightyglider | CC0 1.0 | [OpenGameArt](https://opengameart.org/content/moving-boulder) |
| 75 CC0 breaking / falling / hit sfx | rubberduck | CC0 1.0 | [OpenGameArt](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) |
| Arid ground textures (red_earth_01 only, downscaled) | pansapiens | CC0 1.0 | [OpenGameArt](https://opengameart.org/content/arid-ground-textures) |

## OpenGameArt assets in use

| Asset | Used for |
|---|---|
| Cloudy Skyboxes, `Panorama_Sky_03` (Screaming Brain Studios, CC0) | Sky in `canyon.gd` (`assets/sky/cloudy_skyboxes/`) |
| 75 CC0 breaking / falling / hit sfx, rock clips only (rubberduck, CC0) and Moving Boulder (themightyglider, CC0) | Ambient rockfall and loose-hold break sounds (`assets/third_party/oga_rock_sounds/`) |

- Arid ground textures, red_earth_01 (pansapiens, CC0): `assets/terrain/arid_red_earth/`, open-world ground. https://opengameart.org/content/arid-ground-textures

- Kenney Nature Kit (Kenney, CC0): dry plant, log, stump, tents, fire rings, pot, log stack and stones in `assets/nature/kenney_nature_kit/`, scattered on the open valley floor. https://opengameart.org/content/nature-kit

- Low Poly Camping Assets (Saraskau, CC0): tent, chair, sleeping bag, backpack, cauldron, campfire, sign in `assets/props/saraskau_camping/` (Abandoned Camp). https://opengameart.org/content/low-poly-camping-assets
- `assets/terrain/rock_dusty.png` is the Nature MegaKit desert rock texture downscaled to 1024 and desaturated (derived work, CC0).

## Vertex audio library (generated)

- `Vertex_audio_library/01_Player_Movement` to `06_Extraction` (player, climbing, loot, ambience, combat and extraction sounds): generated by Orange with ElevenLabs. Terms follow Orange's ElevenLabs plan at the time of generation; keep the plan and date on record before any commercial release.
- `Vertex_audio_library/07_Soundtrack` (six tracks): generated by Orange with Suno. Suno's terms depend on the plan used (free-tier output is non-commercial); check before a Steam release.
- Some files were later level-matched with `tools/level_audio.sh` (gain only).

- `assets/nature/stylized_nature_megakit/Leaves_Bush_Green.png`: our recolour (red to the style guide's grass green) of the pack's `Leaves_TwistedTree_C.png`, used by `Bush_Common.gltf` so bushes are not crimson (derived work, CC0).
