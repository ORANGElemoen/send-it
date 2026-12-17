# VERTEX climber: character look

[Suggestion] Original design, not based on any existing game's characters. Orange's reference
screenshots were used for mood only (warm canyon light, chunky readable gear).

## Goals
- **Read at a glance on orange rock.** The walls are sandstone orange, so a climber dressed all
  in orange disappears. Body colours should sit opposite orange (teal, slate, violet) and the
  brief's vivid orange goes on *gear*: helmet, harness, pack lid, toe caps.
- **Silhouette says "climber" from behind.** The camera is mostly behind and below the player
  on the wall, so the back carries the identity: big helmet dome, square pack with a rope coil,
  bedroll on top, harness and chalk bag at the waist.
- **Compact and stylized**, soft-shaded, slightly exaggerated proportions (chunky gear on a
  normal body), no realistic military kit.
- **Cheap to vary.** Rivals and future cosmetics are just a different colour set.

## Kit (same for every look)
| Part | Shape | Why |
|---|---|---|
| Helmet | Rounded dome with a dark rim and small headlamp | Strongest shape at the top of the silhouette |
| Goggles/shades | Strap round the head, dark lens | Gives the blank mannequin face a "look" |
| Neck buff | Colour band on the neck | Small accent between helmet and jacket |
| Jacket | Torso, shoulders, upper arms; forearms long or rolled up | Main body colour |
| Fingerless gloves | Palms coloured, fingers bare | Climbing detail, keeps hands readable |
| Trousers + shins | Hips/thighs, shins either trousers or socks/gaiters | Lower body colour |
| Approach shoes | Dark shoe with coloured rubber toe cap | Feet read on footholds |
| Backpack | Box body, coloured lid, bedroll on top, rope coil on the back | Signature back silhouette |
| Harness | Waist belt, leg loops, carabiners on the hips | Climber identity from the front |
| Chalk bag | Small bag at the back of the belt, chalk-white top | Ties into the chalk item |

## Three directions
- **A. Canyon Scout** (chosen by Orange on 2026-12-15 for the player): deep teal jacket, slate trousers, vivid
  orange helmet, harness, pack lid and toe caps, charcoal pack with a cream rope. Best contrast
  on the rock and uses the brief's orange as the accent.
- **B. Sunburst Guide**: orange jacket, charcoal trousers, cream helmet, grey pack, gold rope.
  Closest to the concept poster, but the jacket blends into the wall. Good as a rival team.
- **C. Dusk Drifter**: lavender jacket with rolled sleeves, cream trousers, coral socks and
  gloves, mustard helmet, olive pack. Takes the brief's pastel sky colours. Good as a rival team.

## How it's built [Built]
- `characters/climber_look/` holds everything: `ClimberLook` (resource with every colour),
  `looks/*.tres` (one per direction, edit in the Inspector), `climber_body.gdshader` (paints
  clothes onto the UAL mannequin by bone, so no new model is needed), and `ClimberDresser`
  (adds the shader and the gear as primitive meshes on `BoneAttachment3D`s).
- `player.gd` and `climber_rig.gd` each call `ClimberDresser.dress(model)` once after loading
  the mannequin, so the ground character and the climbing character always match.
- **F3** cycles the looks in game. `render_lineup.gd` renders all looks side by side.
- No new third-party assets: the gear is primitive meshes, the body is the CC0 mannequin.

## Next [Suggestion]
- Orange wants to keep the character basic for now: customization and better character
  assets come later. When they do: replace the primitive gear with CC0 props or a quick
  Blender pass, add a face (eyes or a printed buff) and a few per-look variations (cap
  instead of helmet, different pack shapes) for rivals.
- Gear on the model can show the loadout later: rope only when carried, chalk puff when used.
