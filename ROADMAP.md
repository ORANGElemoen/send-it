# VERTEX: roadmap

Order follows the master plan phases. The audit moved some Phase 4 items earlier (fixes that Orange asked for) and put the build early, see "Why the order changed". Each task is one small PR with a test and a note on what Orange should try.

## Status update 16 Dec
P1-1 is mostly done: the WAV fix (commit 343999d), tutorial test (PR 25) and restart/F1 fixes (PR 26) are merged. Left from P1-1: Orange confirms a clean launch on the laptop. The Windows export (P6-1) has moved to its own thread.

## Next task (single most important)
**P1-1 Clean launch pass.** Re-encode `ui_accept`, `ui_deny`, `ui_ting_coins` to PCM; make `tutorial_test` pass on the new controls; fix R and F1 (see below); confirm no errors on import or launch on the laptop.
Acceptance: fresh clone + import prints no errors; all 11 tests pass; Orange confirms F1 opens the tuning panel and knows what R does.
Dependencies: audio thread (WAVs), tutorial thread (test), combat thread (R and F1), all already in progress.

## Phase 1: stabilise
| # | Task | Acceptance |
|---|---|---|
| P1-1 | Clean launch pass (above) | as above |
| P1-2 | Repeat and fix `Identifier not found: Vitals` on Orange's laptop | clean editor launch after reimport |
| P1-3 | Docs housekeeping: README controls and test list, CLAUDE.md missing workflow.md link, orphan `_tower.gd.uid`, win-panel text | docs match code |
| P1-4 | Tests for gaps: real fall damage, injured grip, R flow, pistol/rifle `Vitals.on_hit`, camera | new assertions pass |
| P1-5 | Decide what R means: no unconfirmed pack loss; one "retry" rule | Orange agrees; test |

## Phase 2: climbing (difficulty pass 16 Dec, plan C with Orange)
PR 1 done: sparser holds, loose holds (Uncharted), stricter grip. Pitons done (16 Dec). Next: PR 3+ the loop (P3-1 to P3-4 below, plus a starter kit on retry). Research: `loop-research/` in the project files.
Playtest by Orange for feel; add hold-type feedback if wanted; real-fall test. No rewrite planned.

## Phase 3: extraction loop
| # | Task | Acceptance |
|---|---|---|
| P3-1 DONE | Lootable death bag (listen to `pack_dropped`, spawn pickup with the lost items) | die, return to the spot, bag holds the items |
| P3-2 DONE | Sensible retry after death (starter kit or return to camp) | no empty-handed dead end |
| P3-3 DONE | Save quest state | quests survive restart; rewards not farmable |
| P3-4 DONE (small step) | Rivals race and loot (small step: one rival heads for the extraction) | observable in a test |

## Phase 4: loot, inventory, progression (Orange's requests, prioritised)
| # | Task | Acceptance |
|---|---|---|
| P4-1 (done 16 Dec, awaiting Orange's play) | **Right-click quick move**: stash to pack, pack to stash; guns and tools go straight to the belt; short load animation; same result as dragging | test: right-click moves items, guns land in belt |
| P4-2 (done 16 Dec, awaiting Orange's play) | **Left-click item menu**: To belt / To pouch / To pack / Split / Drop; split stacks into chosen sections | test: split 10 into 4 + 6 across sections |
| P4-3 (done 16 Dec, awaiting Orange's play) | **Hold-to-use consumables**: pressing a belt number selects; holding use shows a centre progress bar (bandage, medkit, etc.); releasing cancels | test: tap does not consume, hold completes, cancel keeps item |
| P4-4 | Profile safety: backup and versioned save, atomic write, guard `count` | corrupt file test |
| P4-5 | Item icons for items still on shared SVGs | no `unknown.svg` in a full item list |

## Phase 5: combat
Fix `Vitals.on_hit` for guns; let rivals use their weapons only if the loop needs it. No large weapon roster.

## Phase 6: polish and build
| # | Task | Acceptance |
|---|---|---|
| P6-1 | **Windows export preset** (pulled forward; done 16 Dec, launched on the laptop; icon and version 0.1.0 done): preset, excludes (tests, tools, docs, unused packs), gate F1 panel to editor or a debug flag, icon | exported exe launches on the laptop |
| P6-2 | Record the source and licence of `Vertex_audio_library` and the loading art; check Sonniss redistribution terms | CREDITS.md complete |
| P6-3 | Audio: wire the 5 missing sounds, convert large wavs to ogg, add an audio asset tracker | tracker file; repo smaller |
| P6-4 | Menu and loading artwork: separate images, no UI baked in | per master plan section 2 |
| P6-5 | Performance: measure on the RTX 4050, terrain LOD, tree LOD, async world build | frame time numbers recorded |
| P6-6 | Another person plays an exported build | feedback logged |

## Why the order changed
- The Windows export is pulled forward from the end of Phase 6 to right after stabilising, because export problems (read-only `res://`, excludes, templates) are cheap to find early and expensive late.
- Orange's inventory and consumable requests are placed in Phase 4 but scheduled before Phase 3 extras if Orange prefers; they are small and visible.
- Multiplayer stays out. When touching Vitals, Inventory and Player, prefer player-owned components over new global state (audit section 8).
