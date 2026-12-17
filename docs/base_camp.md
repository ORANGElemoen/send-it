# Base Camp: the safe hub

Built 15 Dec 2026 from Orange's ask: a neutral climbing village where new players start,
pick up quests, buy, sell and gamble, and take a van out to the open world.
Genre inspiration only (the safe-zone hubs of extraction shooters); everything here is our own.

## Layout (`scripts/base_camp/camp_builder.gd`)
About 90 m across inside a ring of big boulders; the plaza alone is 30 m wide, so ~20 players
can stand around without crowding.

| Place | Where | Who |
|---|---|---|
| Campfire and log benches | middle of the plaza | |
| Route Board | north of the fire | Old Mags: quests |
| Juniper's Gear Loft | west | Juniper: buy and sell gear, one quest |
| Lucky Ray's Dice | east | Lucky Ray: dice gambling |
| Canyon Shuttle (van) and road | south-east | Dusty: ride to the canyon |
| Camp Boulder (4 m, V0) | far north, behind the board | practice climb, a quest |
| Tents | round the edge | your own tent (south-west), bought from Juniper: stash chest, cot, learning bench. See `docs/tent.md` |

The road leaves camp through a gate you can't walk past: the van is the only way out.

## Look (art pass, 15 Dec 2026)
- Props from Quaternius' Fantasy Props and Medieval Village MegaKits (CC0, `assets/props/`):
  market stalls for the Gear Loft counter and Lucky Ray's cart, benches, stools, barrels, crates,
  chests, lanterns and torches, ropes and tools, coins and mugs, a cooking pot over the fire,
  wooden fences along the road.
- Built in code: A-frame tents with ridge poles, tied-back door flaps, guy ropes, bedrolls and
  kit by the door; Juniper's canvas wall tent; the fire's tripod, logs and smoke.
- NPCs are dressed with `ClimberDresser` in their own looks (`characters/npc_looks/*.tres`),
  with a camp hat instead of a helmet (`CampNpc.hat`: brim, beanie, cap, bandana), the pack
  hidden unless `wear_pack`, and an optional prop in hand (`hand_prop`).
- Cleanup (Orange's playtest, 15 Dec): place names are painted wooden signboards and planks
  (`CampBuilder._signboard`, `_plank`), not floating text; the van has its name painted on the
  sides. Crates stack on each other by their bounding boxes (`_stack_on`), counter items sit on
  measured surface heights. The anvil and axe
  by the fire are replaced with a firewood pile.
- Modern camp (Orange's playtest, 15 Dec): the medieval props are out. `CampGear` builds
  modern camping gear from shapes: folding tables and camp chairs, coolers, a two-burner stove,
  enamel mugs, battery lanterns, water jugs, duffels, gear bins, rope coils and a topo map.
  No pot or tripod over the fire (camp chairs and coolers round it, a cook table beside it).
  The Gear Loft tent has an open front with no beam; Juniper stands behind a folding-table
  counter with real item models (`LootModel`) on it. Lucky Ray plays at a felt-topped folding
  table with nothing over his head; his name board stands beside it. The Canyon Shuttle is the
  Kenney Racing Kit pickup truck (CC0), with a name board by the road.
- Still wanted: Kenney's Survival Kit (CC0: tents, campfire, bedrolls) can't be downloaded from
  this workspace; real tents and a campfire model would be the next upgrade.

## Talking (`dialogue_box.gd`, `camp_dialogue.gd`)
Walk up to someone and press E. Click an answer or press its number; Esc closes.
Each NPC's lines are small functions in `camp_dialogue.gd`. A choice can run an action:
`accept:<quest>`, `turn_in:<quest>`, `buy:<item>:<price>`, `sell:<item>`, `bet:<amount>`,
`travel`. Shop and quest menus are built from the current stash and quest log.

## Quests (autoload `Quests`, `quest_log.gd`)
States: locked, available, active, ready (done, go hand it in), done.
Gameplay reports what happens: `report_send(route, area, difficulty)`,
`report_loot(name, value)`, `report_extract()`. Fetch quests check the stash.

| Quest | From | Goal | Reward | Unlocks after |
|---|---|---|---|---|
| Warm-up | Old Mags | Top out the Camp Boulder | 50 Bolts | |
| First Send | Old Mags | Top out the canyon wall | 150 Bolts, 2 chalk | Warm-up |
| The Lost Axe | Juniper | Bring back the Old ice axe from the canyon wall | 250 Bolts, rope | |
| Pack Mule | Old Mags | Extract 300 Bolts of loot in one run | 200 Bolts | First Send |
| Black Diamond | Old Mags | Send a V5+ route | 400 Bolts | First Send |
| The V7 Project | Old Mags | Send a V7 | 800 Bolts, 5 chalk | Black Diamond |

Canyon grades for quests: Practice Slab V1, Start Wall V3, Red Spire V4, hard walls V6, Extraction Tower V7
(double black): topping it out is the V7 Project.

## Money and items (`economy_link.gd`)
Base Camp never stores money itself. `EconomyLink` calls the economy system's `Inventory`
autoload (add_money, spend_money, get_money, add_item, has_item, remove_item, item_info,
sell_item, buy_item, end_expedition; the canyon scene starts the expedition itself). Money is in **Bolts** everywhere.
Your stash is the chest in your own tent (see `docs/tent.md`): pack for a run in there.
Juniper only sells what the learning bench has unlocked (`Learning.is_unlocked`).

## A run
The van starts a run (`main.gd` calls `Expedition.attach`). Only topping out the Extraction Tower
extracts: pack, pouch and belt stay with you, found Bolts to the wallet, quests updated. Then B rides back, or keep
exploring. Going down, pressing R, or riding back (B twice)
before extracting loses the pack, never the pouch.

## Ideas for next [Suggestion]
- Quest chains per NPC, and daily "route of the day" bounties on the board.
- A barter stall that swaps items for items (no money), and rival climbers hanging out in camp.
- Save quest progress to disk.
