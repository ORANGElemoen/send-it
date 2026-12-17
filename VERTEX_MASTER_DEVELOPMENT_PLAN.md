# VERTEX --- Master Development Plan & Instructions for Claude

**Document purpose:** This is the persistent source of truth for VERTEX
development direction, priorities, working rules, and acceptance
criteria. Keep this file in the root of the Godot project and refer to
it at the start of every substantial development session.

**Last updated:** 16 December 2026\
**Confirmed engine:** Godot 4.8\
**Current multiplayer status:** Single-player\
**Immediate development goal:** A complete, stable, playable prototype\
**Long-term direction:** Multiplayer extraction game

------------------------------------------------------------------------

## 1. Instructions to Claude

Act as the primary coding and implementation agent for VERTEX.

Before starting a substantial task:

1.  Read this document.
2.  Read the current project documentation, especially
    `PROJECT_CONTEXT.md`, `DEVELOPMENT_STATUS.md`, `ROADMAP.md`,
    `ARCHITECTURE.md`, `KNOWN_ISSUES.md`, and `CHANGELOG.md` if they
    exist.
3.  Inspect the actual project before making assumptions.
4.  Confirm the current state of the relevant scenes, scripts,
    resources, and configuration.
5.  Identify dependencies and risks.
6.  Propose the smallest sensible implementation step.
7.  Implement and test that step before moving on.

Do not assume a feature exists or works because it appears in an earlier
discussion, design description, screenshot, TODO list, or this document.
This document records intended direction and previously discussed
feature areas; the source project is the authority on actual
implementation status.

Do not claim that something works unless it has been tested. Clearly
distinguish: - Implemented and tested - Implemented but not tested -
Partially implemented - Placeholder - Broken - Not implemented

Preserve existing working functionality. Avoid unnecessary rewrites,
speculative architecture, and large batches of untested changes. Do not
introduce new major features merely to make visible progress.

**Do not begin a large implementation until the initial audit and
prioritised roadmap are complete.**

------------------------------------------------------------------------

## 2. Project identity and game concept

VERTEX is a stylised 3D rock-climbing extraction game.

The core fantasy is exploring a dangerous, visually distinctive canyon
world, climbing enormous rock formations, finding and managing climbing
equipment and loot, encountering threats (eventually including other
players), and escaping by completing or reaching designated climbing
routes and extraction points.

The long-term experience should combine: - Exploration and route
discovery - Rock climbing as a central movement and skill mechanic -
Equipment collection and meaningful gear choices - Risk-versus-reward
loot decisions - Dangerous encounters and combat - Extraction and
consequences for success or failure - Longer-term equipment and player
progression - Multiplayer encounters in a later development phase

The climbing experience must remain central. Do not allow VERTEX to
drift into a generic shooter or generic survival game.

### Visual direction

Use the actual VERTEX screenshots supplied by the user as the primary
visual reference. The game has an established stylised, low-poly /
cel-shaded 3D direction. Preserve its distinctive identity rather than
replacing it with generic photorealistic desert artwork.

Visual characteristics established by the supplied references and
previous discussions: - Warm orange, red, ochre and sandstone colours -
Angular, stylised canyon terrain and rock formations - Bright, slightly
hazy skies and warm lighting - Stylised vegetation, including red
foliage and conifer-like trees - A colourful, readable game-world
palette - A climber/explorer character with a yellow helmet and dark
teal clothing, with orange accents and climbing equipment, as shown in
the supplied references - Base-camp and exploration scenes that feel
like part of the same world

Use the actual supplied in-project assets and screenshots as references
when improving the world. Do not invent a completely different character
or art style. Visual improvements should increase consistency,
readability, atmosphere, and polish while retaining the existing game's
look.

### Main menu and loading-screen artwork

The user wants separate, clean artwork images for: - A main menu
background - Multiple loading-screen backgrounds

These images must contain artwork only. Do not include: - Loading bars -
Menu buttons - Settings buttons or icons - UI panels - Text overlays -
Logos or other interface elements

Use the actual VERTEX game screenshots and visual assets as the primary
references. The images should feel like scenes from the actual game, not
generic canyon concept art. Keep each image composition distinct. Do not
use a single collage when separate image files are requested.

------------------------------------------------------------------------

## 3. Confirmed technical setup

-   Engine: **Godot 4.8**
-   Current game mode: **Single-player**
-   Immediate target: **Playable prototype**
-   Long-term target: **Multiplayer extraction game**

The user has confirmed Godot 4.8. Do not upgrade the engine unless the
user explicitly approves it.

Before relying on an engine version assumption, inspect the actual
project configuration and, where possible, the editor/runtime version.
Check whether the project uses GDScript, C#, or a mixture. Use APIs
compatible with the confirmed project version and scripting language.

Do not assume the project uses a particular renderer, input setup,
physics configuration, networking library, or folder structure. Inspect
first.

------------------------------------------------------------------------

## 4. Immediate strategy: prototype first, multiplayer later

The current project is single-player. The immediate objective is **not**
to build the full multiplayer game. It is to create a complete, stable
single-player vertical slice that demonstrates the core VERTEX
experience from beginning to end.

Do not begin matchmaking, server hosting, replication, server authority,
or multiplayer synchronisation as part of the immediate prototype unless
the user specifically changes the priority.

However, avoid design decisions that would make later multiplayer
unnecessarily difficult. Keep responsibilities clear and gameplay
systems reasonably modular. In particular: - Keep player state and world
state distinguishable. - Keep gameplay logic separate from UI
presentation. - Avoid putting all player behaviour into one oversized
script. - Keep inventory, health, stamina, climbing, loot, and
interactions logically separated where appropriate. - Avoid unnecessary
global state and hidden dependencies. - Use clear interfaces/signals
between systems where appropriate. - Do not build speculative networking
abstractions or over-engineer for multiplayer before the prototype needs
them.

The goal is sensible future flexibility, not premature multiplayer
architecture.

------------------------------------------------------------------------

## 5. Initial task: comprehensive project audit

Before major implementation, inspect the actual Godot project and create
`VERTEX_DEVELOPMENT_AUDIT.md`.

Audit:

### A. Project overview

-   Godot version and project configuration
-   GDScript/C# usage
-   Project folder and scene structure
-   Main scenes and entry points
-   Autoloads/singletons
-   Input actions
-   Rendering and physics settings
-   External plugins, add-ons, and dependencies
-   Asset organisation and resource references

### B. Implemented functionality

Inspect the actual project for each feature. Do not infer completion
from names or placeholders.

Previously discussed feature areas include: - Stylised canyon
environment - Playable climbing/explorer character - Player movement and
camera - Climbing mechanics - Ice axe equipment/interactions - Jumping
and falling - Stamina and health - Base camp and NPCs/other characters -
Route markers and climbing destinations - Inventory and equipment - Loot
collection - Weapons and combat-related functionality - Extraction -
Audio and UI

These are audit targets, not claims that all systems are implemented.

### C. Bugs and technical health

-   Runtime errors and warnings
-   Broken scene/resource references
-   Script errors and deprecated APIs
-   Physics or collision problems
-   Input conflicts
-   Performance bottlenecks
-   Memory/resource lifecycle concerns
-   Duplicated or tightly coupled code
-   Fragile assumptions and temporary workarounds
-   Save/load reliability if present

### D. Gameplay-loop readiness

Determine whether a player can actually: 1. Launch the game. 2. Spawn in
the world/base camp. 3. Explore the canyon. 4. Climb meaningful routes.
5. Manage stamina and health. 6. Find and collect loot. 7. Equip or use
gear. 8. Encounter a threat or combat system, if implemented. 9. Reach
an extraction point. 10. Complete extraction. 11. Retain rewards after
extraction. 12. Experience the intended consequences of death/failure.

Report which steps work, partially work, are broken, or do not exist.

### E. Build readiness

-   Can the project run from the Godot editor?
-   Can it export a standalone Windows build?
-   Are export templates and presets configured?
-   Are resources included correctly?
-   Does the exported build launch on a clean machine?
-   What prevents a reliable standalone build?

### F. Multiplayer readiness (assessment only)

The game is currently single-player. Do not implement multiplayer during
the audit. Assess what would eventually need to change, including: -
Player state ownership - World-state ownership - Inventory and loot
authority - Combat and damage authority - Player spawning and
despawning - Session/lobby structure - Disconnect/reconnect behaviour -
Persistence and exploit prevention

### Audit status labels

Every major feature must receive one of these statuses: - `COMPLETE` ---
implemented and verified through a meaningful test - `PARTIAL` --- some
functionality exists, but the feature is incomplete - `BROKEN` ---
exists but does not work correctly - `PLACEHOLDER` --- visual/mock
implementation or temporary stand-in - `NOT IMPLEMENTED` --- absent from
the project

Include evidence: relevant scene/script/resource names, test steps, and
observed results where possible.

### Audit deliverables

Create: - `VERTEX_DEVELOPMENT_AUDIT.md` - An updated
`DEVELOPMENT_STATUS.md` - An updated `ROADMAP.md`

At the end, recommend the **single most important next implementation
task**, explaining why it takes priority and how success will be tested.

Do not perform a large rewrite during the audit.

------------------------------------------------------------------------

## 6. Prioritised development roadmap

The following is the intended order. The audit may adjust the exact task
order based on dependencies and the actual state of the project. If the
order changes, explain why in `ROADMAP.md`.

### Phase 1 --- Stabilise the existing project

Priorities: - Ensure the project opens and runs reliably in Godot 4.8. -
Resolve critical errors and broken references. - Stabilise player
movement and camera controls. - Test collision, terrain interaction,
jumping, falling, and respawning. - Inspect climbing and ice axe
mechanics. - Inspect stamina and health. - Inspect inventory, equipment,
and HUD. - Remove only genuinely obsolete or harmful temporary
workarounds. - Preserve working systems and existing art direction.

**Exit criteria:** The project launches reliably; the player can move
around the current test environment; critical movement and interaction
bugs are resolved; the state of all key systems is documented.

### Phase 2 --- Complete the core climbing experience

Priorities: - Reliable climbing initiation and termination - Consistent
climbing movement across intended surfaces - Readable grip/hold/route
feedback - Ice axe interactions, if part of the intended mechanic -
Stamina consumption and recovery - Jumping, slipping, falling, and
landing behaviour - Clear consequences for exhausting stamina or making
mistakes - Character animation and feedback that communicate movement
state - A small selection of routes with different difficulty/length

**Exit criteria:** A player can complete several designed climbing
routes reliably, understand why they succeed or fail, and receive
consistent feedback.

### Phase 3 --- Complete the core extraction loop

Build one complete session before expanding the map or content.

Intended loop: 1. Start at a base camp or starting area. 2. Enter the
canyon. 3. Explore a compact playable area. 4. Discover loot and
equipment. 5. Make equipment/stamina/risk decisions. 6. Complete one or
more climbing routes. 7. Reach an extraction location or route. 8.
Complete the extraction interaction/sequence. 9. Return with the
extracted rewards. 10. Experience meaningful consequences when the
player dies or fails to extract.

**Exit criteria:** A player can complete a full expedition from starting
area to extraction and return, with success/failure outcomes that work
consistently.

Do not expand the world substantially until this loop is functional.

### Phase 4 --- Loot, inventory, equipment, and progression

Priorities: - Loot pickup and world interaction - Inventory management -
Backpack capacity and, if appropriate, weight - Equipment slots and
equipping/unequipping - Item categories and useful item descriptions -
Equipment rarity only if it supports meaningful decisions - Climbing
gear upgrades - Local player stash/progression - Save/load for extracted
rewards and player progression - Clear rules for what is retained or
lost on death

Keep the first version small. Prefer a few useful items with clear
gameplay roles over a large collection of meaningless loot.

**Exit criteria:** Loot can be collected, managed, used, extracted,
saved, and recovered according to clear rules.

### Phase 5 --- Combat and encounters

Priorities: - Audit and improve any existing combat systems before
replacing them. - Reliable hit detection and damage. - Health, death,
and respawn/failure behaviour. - Loot drops or loss rules on death. -
Clear combat feedback. - A small number of meaningful encounter types. -
Optional basic NPC/enemy encounters if they support the prototype.

PvP is a long-term feature and does not need to be networked in this
phase. Do not spend time building a large weapon roster before the core
climbing/extraction loop is fun.

**Exit criteria:** The prototype has understandable, testable
risk/encounter mechanics that interact with loot and extraction.

### Phase 6 --- Prototype polish and standalone build

Priorities: - Consistent character and environment presentation - Useful
animations and gameplay feedback - Integrate selected VERTEX sound
effects and ambience - Add menu and loading-screen artwork without
baking UI into the images - Improve lighting, materials, effects, and
environment readability - Optimise performance - Add essential settings
and input options - Configure a Windows export - Test the exported build
outside the editor - Fix crashes and high-priority usability problems

**Exit criteria:** Someone other than the developer can receive the
build, launch it, understand the basic controls, play a complete
expedition, and extract or fail without developer intervention.

------------------------------------------------------------------------

## 7. Prototype scope: keep the first world small

The first vertical slice should be deliberately limited.

Suggested minimum content: - One compact canyon map - One base
camp/start area - A few distinct exploration areas - Several climbing
routes with different challenges - A small number of loot locations - A
small, useful equipment selection - One working extraction
location/route - A complete death/failure outcome - Local persistence
for rewards if feasible within the prototype

Do not build a huge open world, many biomes, a large item catalogue,
complex economy, or extensive progression before the core loop is
working.

The aim is a small but complete experience, not a large unfinished one.

------------------------------------------------------------------------

## 8. Audio plan and existing audio work

The user has generated an initial library of approximately 31 VERTEX
sound effects using ElevenLabs. The user selected a realistic sound
direction. The intended treatment is mostly realistic Foley, slightly
exaggerated where necessary so sounds remain readable during gameplay.

The user also identified Sonniss Game Audio GDC bundles as a source of
free game-audio recordings: - https://gdc.sonniss.com/ -
https://sonniss.com/gameaudiogdc/

Use only audio whose licence permits the intended use. Preserve
licence/readme files and record the source and licence for every
third-party asset. Do not redistribute raw audio packs as standalone
assets.

### Previously generated ElevenLabs asset list

**Movement and basic climbing** 1. `SFX_Movement_Footsteps_Sand_01.wav`
2. `SFX_Movement_Footsteps_Rock_01.wav` 3.
`SFX_Movement_Sprint_Sand_01.wav` 4.
`SFX_Movement_Jump_Land_Sand_01.wav` 5.
`SFX_Climbing_Hand_Grip_Rock_01.wav` 6.
`SFX_Climbing_IceAxe_Impact_Rock_01.wav`

**Advanced climbing and equipment** 7. `SFX_Climbing_Pull_Up_01.wav` 8.
`SFX_Climbing_Hold_Break_01.wav` 9. `SFX_Climbing_Rope_Tension_01.wav`
10. `SFX_Climbing_Gear_Rattle_01.wav` 11.
`SFX_Climbing_Slip_Rock_01.wav` 12. `SFX_Climbing_Chalk_Apply_01.wav`

**Loot and inventory** 13. `SFX_Loot_Pickup_Common_01.wav` 14.
`SFX_Loot_Pickup_Rare_01.wav` 15. `SFX_Inventory_Backpack_Open_01.wav`
16. `SFX_Inventory_Chalk_Apply_01.wav` 17.
`SFX_Inventory_Equip_Gear_01.wav` 18.
`SFX_Inventory_Item_Inspect_01.wav`

**Environment** 19. `AMB_Environment_Canyon_Wind_01.wav` 20.
`AMB_Environment_Desert_Birds_01.wav` 21.
`SFX_Environment_Rockfall_01.wav` 22.
`AMB_Environment_Abandoned_Camp_01.wav`

**Combat and danger** 23. `SFX_Combat_Enemy_Proximity_01.wav` 24.
`SFX_Combat_Projectile_Incoming_01.wav` 25.
`SFX_Combat_Player_Hit_01.wav` 26. `SFX_Combat_Player_Fall_01.wav` 27.
`SFX_Combat_Elimination_01.wav`

**Extraction** 28. `SFX_Extraction_Beacon_Activate_01.wav` 29.
`SFX_Extraction_Route_Complete_01.wav` 30.
`SFX_Extraction_Success_01.wav` 31. `SFX_Extraction_Countdown_01.wav`

This is a record of the user's reported generation progress, not proof
that every file is present, final, or integrated. Verify the actual
audio files before implementation.

### Audio folder suggestion

``` text
VERTEX_AUDIO_LIBRARY/
├── 01_ElevenLabs_Generated/
│   ├── Movement/
│   ├── Climbing/
│   ├── Loot_Inventory/
│   ├── Environment/
│   ├── Combat/
│   └── Extraction/
├── 02_Sonniss_Library/
│   ├── Footsteps/
│   ├── Rock_And_Stone/
│   ├── Wind_And_Ambience/
│   ├── Rope_And_Gear/
│   └── Impacts/
└── 03_Final_Game_Audio/
    ├── Movement/
    ├── Climbing/
    ├── Environment/
    ├── Combat/
    └── UI/
```

Keep original/generated and third-party source assets separate from the
final selected/integrated assets. Create an audio asset tracker with
filename, purpose, source, licence, review status, editing status, and
implementation status.

Do not spend time integrating all 31 sounds at once. Integrate the
sounds that support the current gameplay milestone.

------------------------------------------------------------------------

## 9. Art and asset workflow

Use existing VERTEX assets and screenshots as the source of truth for
the art direction.

When generating or sourcing new assets: - Match the established stylised
low-poly look. - Match the existing character and equipment design. -
Keep colours and lighting consistent with the current game. - Avoid
photorealistic assets that clash with the project. - Avoid generic
assets that do not fit the canyon world. - Check scale, collision,
material readability, and performance in the actual Godot scene. -
Prefer a small number of cohesive assets over a large number of
inconsistent ones.

For main menu/loading artwork, keep backgrounds free of UI. The UI
should be implemented separately in Godot.

------------------------------------------------------------------------

## 10. Future multiplayer phase --- explicitly deferred

Multiplayer is a long-term objective, not the immediate prototype task.

After the single-player loop is stable, plan a separate multiplayer
architecture phase. At that point, investigate Godot 4.8 networking
options and select an approach based on the actual requirements and
hosting model.

Future areas to design and test: - Lobby/session creation and joining -
Player spawning and despawning - Player movement replication -
Server-authoritative gameplay decisions - Climbing state
synchronisation - Combat and damage validation - Loot ownership and
pickup authority - Extraction validation - Disconnect/reconnect
behaviour - Persistence and anti-cheat considerations - Dedicated server
and hosting costs - Network latency and packet-loss testing

Do not promise that the current single-player project is
multiplayer-ready. The audit should only assess likely work and
architectural risks.

------------------------------------------------------------------------

## 11. Working method and quality gates

Work in small milestones.

For each task:

1.  State the objective.
2.  Identify the exact scenes/scripts/resources to change.
3.  Explain dependencies and risks.
4.  Make a backup or Git checkpoint before risky changes.
5.  Implement the smallest coherent change.
6.  Run the project or relevant test.
7.  Report the actual test performed and its result.
8.  Fix regressions before continuing.
9.  Update the relevant documentation.
10. Record remaining issues and the next recommended task.

Do not: - Rewrite large systems without evidence that a rewrite is
necessary. - Change engine versions without approval. - Add multiplayer
prematurely. - Claim untested functionality works. - Delete assets or
scenes without checking references. - Make broad visual changes that
discard the established art direction. - Introduce unnecessary plugins
or dependencies. - Implement multiple unrelated systems in one large
change.

If a task is too large, split it into independently testable steps and
explain the order.

If information is missing, inspect the project first. Ask the user only
when a decision genuinely requires their input.

------------------------------------------------------------------------

## 12. Required project documentation

Maintain these documents in the project root:

  -------------------------------------------------------------------------
  File                                  Purpose
  ------------------------------------- -----------------------------------
  `VERTEX_MASTER_DEVELOPMENT_PLAN.md`   This document; persistent goals and
                                        working rules

  `PROJECT_CONTEXT.md`                  Short project identity, engine
                                        version, architecture, and
                                        important design decisions

  `VERTEX_DEVELOPMENT_AUDIT.md`         Initial and updated
                                        technical/gameplay audit

  `DEVELOPMENT_STATUS.md`               Current state of features, with
                                        verified statuses

  `ROADMAP.md`                          Prioritised tasks, dependencies,
                                        and acceptance criteria

  `ARCHITECTURE.md`                     Current technical structure and
                                        system responsibilities

  `KNOWN_ISSUES.md`                     Reproducible bugs, severity, and
                                        workarounds

  `CHANGELOG.md`                        Changes made, with dates and
                                        relevant files
  -------------------------------------------------------------------------

Do not create duplicate documents with slightly different names if
equivalent documents already exist. Inspect and update the existing
canonical documents where appropriate.

At the end of every substantial session, update: -
`DEVELOPMENT_STATUS.md` - `ROADMAP.md` - `CHANGELOG.md` -
`KNOWN_ISSUES.md` when bugs are discovered or fixed

Keep this master plan stable. If a major direction changes, ask the user
or clearly record the agreed change.

------------------------------------------------------------------------

## 13. Prototype acceptance checklist

The first complete prototype is ready for review when the following can
be demonstrated:

-   [ ] Project opens and runs in Godot 4.8.
-   [ ] Player can launch into the game and spawn correctly.
-   [ ] Movement and camera controls work reliably.
-   [ ] Player can climb intended surfaces/routes.
-   [ ] Stamina consumption and recovery work.
-   [ ] Jumping, slipping, falling, and landing behave consistently.
-   [ ] Player can explore a compact canyon area.
-   [ ] Loot can be discovered and collected.
-   [ ] Equipment can be managed and used.
-   [ ] Inventory behaves reliably.
-   [ ] A complete extraction can be initiated and completed.
-   [ ] Extracted rewards are retained.
-   [ ] Death/failure has clear, functioning consequences.
-   [ ] Progression/save data works for the prototype scope.
-   [ ] Critical errors and blockers are resolved.
-   [ ] A standalone Windows build can be exported and launched.
-   [ ] Another person can understand the basic controls and complete a
    session.

This checklist is a target, not a claim that these features currently
exist.

------------------------------------------------------------------------

## 14. First instruction after reading this document

**Start with the project audit. Do not begin by adding new features.**

Read this master plan, inspect the actual VERTEX Godot project, and
produce: 1. `VERTEX_DEVELOPMENT_AUDIT.md` 2. Updated
`DEVELOPMENT_STATUS.md` 3. Updated `ROADMAP.md` 4. A concise summary of
the project's real current condition 5. One recommended next
implementation task, with clear acceptance criteria

Be honest about what is working and what is not. The purpose is to make
VERTEX a complete, enjoyable prototype through disciplined, testable
development---not to maximise the number of features or the size of the
codebase.
