# VERTEX art style guide

One page. If a new asset breaks a rule here, fix the asset, not the rule.
Reference art: `assets/branding/vertex_logo.png` and `Vertex loading screens/`.

## The look in one line
A warm, glowing canyon at golden hour: layered red-orange sandstone with clean planes,
violet shadows, peach haze in the distance, and small cool accents (teal, green, white)
that pop against the rock. Stylized, never realistic, never medieval.

## Palette
The whole game lives on one ramp. The post shader (`look_post.gdshader`) pulls warm
pixels onto it, so assets that are slightly off still end up in the family.

| Role | Colour | Hex |
|---|---|---|
| Deep shadow | plum | `#1F0F33` |
| Shadow | wine | `#5C1F45` |
| Rock shade | crimson | `#B83829` |
| Rock mid | burnt orange | `#F27D33` |
| Rock light | apricot | `#FFC47A` |
| Sun / highlight | cream | `#FFF0D2` |

Accents (use sparingly, they are what the eye finds first): teal `#2FA7A0` (gear, pads,
the climber's jacket), sun yellow `#FFC93C` (holds, routes, loot), grass green `#6C9A3A`,
chalk white `#EFE6D8` (stone, ropes). Hostile things (storm, rivals) lean red-violet.
Rule of thumb: about 80% warm ramp, 15% neutral, 5% accent.

## Light
- One sun, low and warm (`#FFE2B8`). Light comes in three clear steps (shade, half, full),
  not a smooth gradient. This is `vtx_ramp()` in `assets/terrain/vertex_toon.gdshaderinc`.
- Shadows are violet, never black. Ambient is a cool violet-blue wash.
- Faces turned from the sun get a thin warm rim light, so shapes separate from each other.
- A soft halo around the sun when it is on screen. Distance fades to peach haze
  (fog sun scatter + aerial perspective), so far mesas are lighter and hazier than near rock.

## Materials
- **Rock**: clean planes, not noise, with dark desert-varnish streaks running down the wall and pale cross-bedding bands (see Orange's Red Rock reference photos). The rock texture is calmed toward its average colour,
  canyon strata (thin darker, redder horizontal bands) run through every cliff, edges catch
  rim light. One shader for all stone: `assets/terrain/vertex_rock.gdshader`.
  Always build stone with `MapKit.rock_material(tint)` or `MapKit.rock_shader(...)`.
- **Ground**: the same family as rock, a touch lighter and dustier (`terrain.gdshader`).
- **Wood**: warm mid-brown, visible planks, no gloss. Cloth and tents: flat saturated colours
  with one darker fold shade. Metal: dull, slightly cool grey, never chrome.
- **Plants**: canyon desert plants in soft clumps: golden dry grass tufts, silvery sage bushes, dark junipers. `assets/nature/vertex_plant.gdshader` recolours the MegaKit grass and bushes (`MapKit.desert_up`). Never lone props.
- Roughness stays high. Nothing is shiny except water and wet rock.

## Outlines and edges
Thin warm-brown ink lines where brightness changes sharply (post shader, "outline"). They are
subtle: about one pixel, never black. Do not add outline meshes to assets.

## Shape language
Chunky, faceted, slightly exaggerated. Cliffs are blocks and ledges with flat tops, arches
and spires like the loading screen. Props are simple and readable at 50 m.

## UI
Warm dark glass panels, cream text, orange for hot things, teal for safe or info.
No floating place names: flag or compass icon plus distance only.

## Presets (F4 in game)
`Off`, `VERTEX` (signature, default), `Golden Hour`, `Storybook`, `Logo Glow`.
`VERTEX` turns on everything above. `Off` also switches the rock and terrain shaders back to
plain lighting (global shader uniform `look_toon`, set by the `Look` autoload).

## Checklist for a new asset
1. Colours sit on the palette (or are one of the accents).
2. Looks right with `Off` and with `VERTEX` (press F4).
3. Stone uses the VERTEX rock shader.
4. Readable against rock at distance: lighter, cooler or more saturated than its background.
5. Licence recorded in `CREDITS.md`.
