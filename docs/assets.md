# Asset catalogue

What free third-party assets the project has, and what each is good for in VERTEX.
Every pack is CC0 (public domain). Licences are copied into each pack folder and listed in
`CREDITS.md`. Nothing here is placed in a scene yet: drag a `.gltf`/`.glb` into a scene to use it.

Layout: `assets/<category>/<pack>/`, one flat folder per pack (models, `.bin` and textures side
by side, so there are no `Textures/` vs `textures/` case problems on Windows). The Base Camp art
pass uses the same two Quaternius folders under `props/`.
Contact sheet of everything: `/mnt/project-files/assets/asset-packs-contact-sheet.png`.
Re-render it with `tools/asset_thumbs.gd` (instructions at the top of the script).

## In the repo

| Folder | Pack | Size | Good for in VERTEX |
|---|---|---|---|
| `characters/universal_animation_library/` | Quaternius Universal Animation Library | 6 MB | The player mannequin and its animations (already used). |
| `nature/stylized_nature_megakit/` | Quaternius Stylized Nature MegaKit (subset) | 29 MB | Rocks, boulders, trees, grass (already used by the walls and map). |
| `props/fantasy_props_megakit/` | Quaternius Fantasy Props MegaKit, Standard (52 of 100 models) | 13 MB | **Loot and camp life.** Chests, crates, barrels and pouches for loot caches; coin piles for Bolts; rope coils and a pickaxe for climbing gear on display; lanterns, torches, tables, benches, stools, beds, workbench, whetstone, anvil, market stalls and a cart for Base Camp traders; a training dummy for the combat test. |
| `props/medieval_village_megakit/` | Quaternius Medieval Village MegaKit, Standard (41 of 182 models) | 16 MB | **Base Camp huts and the Abandoned Camp.** Modular plaster and stone walls with doors and windows, plank and tile roofs, wooden floors, stairs, balcony rail, fences, a wagon, a crate and vines. Snap pieces together for trader huts and ruined shacks. |
| `weapons/kenney_blasters/` | Kenney Starter Kit FPS (models and sounds only) | 0.3 MB | Two chunky toy-like guns (blaster, repeater) as placeholder ground guns or the flare pistol, plus shot, weapon-swap, jump, land, footstep and hurt sounds. |
| `vehicles/kenney_racing/` | Kenney Starter Kit Racing (models and sounds only) | 0.9 MB | Four colours of pickup truck (the yellow one is the Base Camp Canyon Shuttle), a motorbike, a small tent-camp decoration, and engine, impact and skid sounds. |
| `third_party/kaykit_adventurers/` | KayKit Adventurers 1.0 | 19 MB | Five rigged characters with animations (barbarian, knight, mage, rogue, hooded rogue) plus weapons and shields. Different style and skeleton from our mannequin: try before committing. |
| `third_party/kaykit_dungeon_remastered/` | KayKit Dungeon Remastered 1.0 (203 models) | 9 MB | Cave walls, floors, stairs, chests, barrels, torches for the explorable caves. |
| `third_party/kaykit_furniture_bits/` | KayKit Furniture Bits 1.0 (53 models) | 1 MB | Beds, chairs, tables, shelves and lamps for hut interiors. |
| `third_party/quaternius_lowpoly_guns/` | Quaternius Ultimate Gun Pack (55 models, FBX) | 2 MB | Pistols, revolvers, rifles, shotguns, snipers, scopes and other attachments. |
| `third_party/quaternius_character_outfits/` | Quaternius Modular Character Outfits - Fantasy, Standard | 17 MB | Peasant and ranger outfits, male and female, whole or in parts. **Bone names differ from our mannequin**, so it needs retargeting (a bone map in the import settings) before our animations play on it. |

### What was trimmed
- Textures in the two Quaternius MegaKits were scaled from 2048 to 1024 px (4096 to 1024 for
  the noise map) to keep the repo small. They still look sharp at prop size. If a hero prop
  needs more detail, take the original from the store download.
- Only the glTF export is kept (no FBX/OBJ). Unused models were left out; to add more, download
  the pack again from the Godot Asset Store and copy the `.gltf`, its `.bin` and any texture it names.
- Kenney kits: only the models and sounds, not the kit's example game code.

## Still to get

kenney.nl blocks scripted downloads, from the cloud and from the laptop, so its packs need a person
to click Download. The others have not been fetched yet. Licences below are as stated on each page; re-check when you
download.

| Pack | Licence | Where | Good for |
|---|---|---|---|
| Quaternius Toon Shooter Game Kit | CC0 (checked on quaternius.com) | quaternius.com/packs/toonshootergamekit.html (Google Drive link) | More stylised guns and props. |
| Quaternius Survival Pack | CC0 (checked) | quaternius.com/packs/survival.html | Tents, campfire, axes, backpack, food: expedition loot and camp. |
| Kenney Blaster Kit | CC0 | kenney.nl/assets/blaster-kit | More toy guns, scopes and ammo. |
| Kenney Furniture Kit | CC0 | kenney.nl/assets/furniture-kit | Simple low-poly furniture for hut interiors. |
| Kenney Car Kit | CC0 | kenney.nl/assets/car-kit | A real van, jeeps, more vehicles. |
| Kenney Game Icons | CC0 | kenney.nl/assets/game-icons | UI icons. |
| Kenney Impact Sounds, RPG Audio, Music Jingles | CC0 | kenney.nl/assets | Hits, footsteps, coins, extraction win jingle. |
| Kevin MacLeod music | CC BY 4.0 (needs a credit line) | incompetech.com | Background music. Add the credit to `CREDITS.md` if used. |

Not taken: Quaternius Modular Sci-Fi MegaKit (on the store, CC0, but sci-fi corridors don't fit
the warm canyon).

## OpenGameArt additions (16 Dec)

- `assets/sky/cloudy_skyboxes/canyon_haze.png`: Cloudy Skyboxes panorama 03 (CC0), used as the world sky in `canyon.gd`; procedural sky stays as a fallback. The other 49 skies are in `assets_incoming/opengameart/cloudy_skyboxes/`.
- `assets/third_party/oga_rock_sounds/`: rock falling/breaking/hit clips and boulder sounds (CC0). Catalog ids `rock_fall`, `rock_break`, `rock_hit`, `boulder_drop`, `boulder_move`. `Audio.rockfall_burst()` is played now and then by `AmbientRockfall` in the open world; `Audio.rock_break_at(pos)` is ready for crumbling holds.
- Looked at and not used: Kenney Nature Kit tents/cacti and the Saraskau camp set (flat toy look clashes with the Quaternius style and the camp's own tents). They stay in `assets_incoming/opengameart/`.
