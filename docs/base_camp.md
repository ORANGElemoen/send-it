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
| Tents | round the edge | (future: your own tent = stash) |

The road leaves camp through a gate you can't walk past: the van is the only way out.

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
| Warm-up | Old Mags | Top out the Camp Boulder | $50 | |
| First Send | Old Mags | Top out any canyon route | $150, 2 chalk | Warm-up |
| The Lost Axe | Juniper | Bring back the Old ice axe from the canyon wall | $250, rope | |
| Pack Mule | Old Mags | Extract $300+ of loot in one run | $200 | First Send |
| Black Diamond | Old Mags | Send a V5+ route | $400 | First Send |
| The V7 Project | Old Mags | Send a V7 | $800, 5 chalk | Black Diamond |

Canyon route grades for quests: Start Wall V3, map routes by grade (easy V1, medium V4,
hard V6), so the Extraction Tower counts for Black Diamond. Nothing is V7 yet.
In the canyon, B rides back to camp at any time; before you extract, the run's loot is lost.

## Money and items (`economy_link.gd`)
Base Camp never stores money itself. `EconomyLink` calls the economy system's `Inventory`
autoload (add_money, spend_money, get_money, add_item, has_item, remove_item, item_info,
sell_item, buy_item, end_expedition; the canyon scene starts the expedition itself). If that autoload isn't in the
project yet, a small stand-in wallet ($150 to start) and stash keep the hub playable.

## Ideas for next [Suggestion]
- Your own tent as the stash and loadout screen.
- Quest chains per NPC, and daily "route of the day" bounties on the board.
- A barter stall that swaps items for items (no money), and rival climbers hanging out in camp.
- Save quest progress to disk.
