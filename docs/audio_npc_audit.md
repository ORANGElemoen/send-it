# Audio and NPC audit (16 Dec 2026)

Scope: every sound hook and every Base Camp / world NPC flow. Shuttle code and rival AI are out of scope (other threads).

## What already had sound
Footsteps (sand/rock, sprint), jump/land, grip, slip, pull-up, chalk, pad landing, loot pickup (common/rare), inventory open/close/equip, all
buttons (click), dialogue open (accept), money (coins), quests done, learning, combat (guns, axe, rocks, hit marker, reload), headlamp, campfire bed,
wind bed, birds, extraction beacon/success, elimination, music by situation.

## Gaps found (this PR fixes the first block)
Fixed in PR 1:
- Pitons: placing, recovering, a failed placement and a catch all made no sound. The catalog even had an unused `climbing_iceaxe_impact_rock`.
- Dropping an item or your whole pack on death made no sound.
- Quests: accepting and "ready to hand in" were silent (only "done" played).
- NPCs: no voice at all. Base Camp NPCs, world traders and campers now murmur at a pitch per person (synthesized, nothing to license).
- Ray's dice: no rattle, no win/lose sound.
- Failures (not enough money, can't afford, no room, nothing to hand in) were silent in dialogue and in Juniper's shop window.

Still open (next PRs, see bottom of this file as they land):
- Unused catalog entries: `boulder_drop/move`, `rock_hit`, `inventory_item_inspect`, `tent_cot_rest` (only the tent plays it).
- Dead dialogue nodes in `camp_dialogue.gd` (`juniper` `buy`/`sell` nodes are unreachable since the shop window replaced them).

## NPC flow notes
- Both of Juniper's first two choices open the same shop window. Left as is: the window handles buying and selling.
- Ray bets still ting the coin sound on the stake leaving the wallet. Acceptable, listed for Orange to judge.
