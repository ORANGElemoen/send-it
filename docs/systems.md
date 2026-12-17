# VERTEX: money, inventory, health and stamina

Labels as in `gdd.md`: **[Suggestion]** = Claude's proposal for Orange to accept or reject,
**[Built]** = in the prototype now, **[Ask]** = waiting on Orange. Numbers live in `tuning/tuning.tres`.

## The idea in one line
Three meters, each with its own job: **Grip** is your forearms (seconds), **Stamina** is your
lungs and legs (a minute), **Health** is your body (the whole expedition). What you carry
makes all three worse, and what you lose when you go down is what makes the run tense.

## Currency [Built]
- One currency: **Bolts** (shown as `B 120`). Earned by selling loot and finishing quests at
  Base Camp, spent at traders, on gear and on gambling. Easy to rename.
- Money in your wallet is safe. **Cash you find on a run** ("Loose Bolts", e.g. the Cash tin
  on the test wall) is an item in the pack until you extract: lost if you go down, safe if
  you move it into the chalk pouch. Extracting pays all of it into the wallet. (Orange, 15 Dec.)
- Starting money: `starting_bolts` (250).

## Inventory [Built]
Three containers:

| Container | Size | Lost when you go down? |
|---|---|---|
| **Pack** (on your back during an expedition) | 12 slots, any weight | Yes, everything in it |
| **Chalk pouch** (secure pouch on your harness) | 2 slots, max 2 kg per slot | No |
| **Stash** (the chest in your tent at Base Camp) | 60 slots | Never |

- Items stack (chalk x3). Every item has a weight, a value and a kind: valuable, gear,
  consumable, quest.
- **Weight ties into climbing:** pack weight is the climber's `carried_weight`, so every kg
  adds 4% grip drain (existing rule). It also makes stamina drain faster on the ground, and
  over `heavy_pack_kg` (18 kg) you can't sprint.
- Loot boxes on the wall go into the pack. If the pack is full they stay on the wall.
- **Extract** (reach the summit) or ride back by shuttle: pack, pouch and belt stay as they are (stash things yourself at your tent); found Bolts go to the wallet and the run's value is counted.
- **Go down** (health hits 0): the pack is lost; the chalk pouch and stash are safe.
  The pack drops where you fell (`Inventory.pack_dropped(items, where)`) so AI rivals or later
  players can loot it. Confirmed by Orange (15 Dec). Starting again with / mid-run counts as
  abandoning the pack.
- Press **I** (or B) for the inventory screen: pack, pouch, stash, weight bar, money.
  Click an item to use it (food, bandage, chalk) or move it between pack, pouch and stash
  (stash only inside your tent, see `docs/tent.md`).

## Moving, dropping, using and trading [Built]
- **Drag and drop** any item between belt, pack, pouch and stash (`Inventory.move_to_slot`). On the
  belt it lands in the slot you drop it on; dropping on a full slot swaps them.
- **Drop** an item (button, or drag it out of the window): it lies at your feet as a 3D pickup
  (`ItemPickup`, no floating name). Press E on it to take it (walking over does nothing)
  first. Rivals or other players can `take()` it.
- **Use** shows what happened ("Bandage  Patched up: +25 health") or why nothing did ("Already at full
  health", "Stamina is already full", "Chalk only helps on the wall"). Signal `Inventory.use_feedback`.
- **Juniper's shop** (`ShopScreen`): see-through two-panel window. Drag from her side to yours to buy
  (red price), from yours to hers to sell (green price). Tier 2+ gear shows greyed and locked until
  learned at the tent's bench (`Inventory.is_unlocked`, which asks the `Learning` autoload when present).
- **Stash reach**: `Inventory.stash_open` (the tent thread sets it) and `stash_reachable()`. Away from
  the stash, buys and pickups go in the pack only, never straight into the stash.
- Test: `tests/inventory_test.gd` (drag/drop, drop and pick up, using items, the shop, and carrying
  everything Base Camp -> canyon -> Base Camp).

## Health [Built]
- 100 HP. Lost on hard landings (`fall_damage_per_m` per metre over `hard_landing_m`) and to
  combat hits **on the ground or on ledges**. On the wall, hits drain grip instead (the
  combat rule Orange chose).
- Below 30% you are **injured**: stamina comes back at half speed and grip max is lower,
  so you climb weaker until you heal.
- Healing: bandages and first-aid kits from the inventory, and a full heal at Base Camp.
- 0 HP: you go down, lose the pack, and wake up at Base Camp.

## Belt and hotbar [Built]
- 5-slot **belt** on your harness, shown as the hotbar at the bottom of the screen.
  Keys **1-5** pick a slot; the **mouse wheel** cycles weapons and tools.
- Starter belt: 1 Ice axe, 2 Throwing rocks, 3 Flare pistol, 4 Chalk x2, 5 Bandage.
  Rock and flare counts on the hotbar are live from combat.
- Picking a consumable slot (chalk, bandage, food) uses it at once; anything else goes in
  your hands (`Inventory.equipped_changed(item_id)`, `Inventory.equipped_item()`). Combat
  hooks in with a `PlayerCombat.equip(item_id)` method if it has one.
- The belt comes home when you extract, but is lost with the pack if you go down. The stash
  starts with a spare ice axe, flare pistol and rocks.
- Move things on and off the belt in the inventory screen (I).

## HUD [Built]
Flat icons for every item and meter (`assets/ui/icons/`, drawn for VERTEX). Top-left money and
pack weight with a pip per pack slot; top-centre compass with markers for each route and the
extraction tower: icons only, overlapping icons culled (extraction, then nearest, wins), and only the one you face gets its name and distance; top-right height, run time and best;
bottom-centre the hotbar; bottom-right health and stamina; the grip ring sits on the right edge
of the screen. Loot boxes show their item's icon in the world.

Items use a picture rendered from their 3D pickup model (`scripts/loot_model.gd`) instead of a
flat icon, so what you see in the pack matches what lies on the ground. The pictures live in
`assets/ui/item_icons/`; after changing or adding a model, re-run
`godot --path . --rendering-driver opengl3 --script res://tools/item_icons.gd` (needs a display).
Meters and containers keep their flat SVGs.

## Stamina [Built]
- 100 points. Drains while sprinting, jumping and climbing (slowly, `climb_stamina_per_sec`),
  faster with a heavy pack. Comes back while walking or standing, after a short pause.
- **Grip and stamina are separate** (Orange, 15 Dec 2026): grip is only for climbing,
  stamina only for the body. The old link (low stamina caps grip) is still in the code behind
  `stamina_caps_grip` in tuning, off by default.
- At 0 stamina you can't sprint or jump until it's back above 20%.

## Roaming traders [Built]
Five traders and four resting climbers stand in camps across the open map (`scripts/traders/`):
Rook and Wren in the valley, Big Bram on the Lower Shelf, Sable on the Middle Terraces and Old
Hollis at High Camp. Walk up and press E.
- **Selling:** a trader buys things from your **pack** (not the belt, pouch or stash) at a share of
  their Base Camp value, and **more** than Base Camp: `trader_pay_rate` 115%, plus 5% / 10% / 15% for
  each level up, plus `trader_specialty_bonus` (20%) for what they collect (Rook and Sable gear, Wren and
  Hollis valuables, Bram food and medicine). The premium is the reward for the risk below.
- **The window** is a titled panel ("WREN · Curio hunter") with your pack on the left and a "for sale"
  table on the right. Click or drag a stack across (right click moves one), see the price on the tile
  and the total next to what Base Camp would pay, then press Sell. Grids scroll; the panel never fills the screen.
- **Payment is Loose Bolts in your pack.** The wallet doesn't change until you extract. If you go
  down first, the cash drops with the pack in the death bag, where anyone can loot it. The chalk
  pouch is always safe, so the screen has a "Tuck Bolts in pouch" button (2 slots, 2000 Bolts each).
- The world keeps running while you trade (no pause), so a rival can still hit you at the counter.
  Going down closes the screen.
- Campers (Tess, Finn, Ida, Otto) don't trade; E gives a tip.
- Placement is seeded: each person takes flat free ground in their zone, `trader_spacing` m apart.
- Tuning: "Roaming traders" group. Code: `WorldTraders` (placement), `WorldTrader` (person, prices),
  `TraderDesk` (E prompt), `TraderScreen` (sell window), `Inventory.sell_to_trader`, `secure_bolts`.
- Not done yet: traders on the world map (M), buying from traders on the map, rival
  looting of the bag, traders that move between camps.

## How the meters talk to each other
```
pack weight --> grip drain (+4%/kg)   --> slip --> fall --> health damage
pack weight --> stamina drain
health < 30% --> stamina regen halved, grip cap lowered
hits on wall --> grip   |   hits on ground --> health
```

## Code (for other threads) [Built]
Autoloads, all usable from any scene:
- `Wallet`: `get_money()`, `add_money(n)`, `spend_money(n) -> bool`, signal `money_changed`.
- `Inventory`: pack / pouch / stash, plus the Base Camp API: `add_item(id, count)`,
  `has_item(id, count)`, `remove_item(id, count)`, `add_money`, `spend_money`, `get_money`,
  `sell_item(id, count)`, `buy_item(id, count, price)`, `item_info(id)`,
  `begin_expedition()`, `extract()`, `lose_pack()`, signals `item_added`, `changed`, `pack_dropped`. `end_expedition()` = `extract()`.
- `Vitals`: `health`, `stamina`, `damage(amount, source)`, `heal(n)`, `restore_stamina(n)`,
  `bind(player, climber)` once per scene, signals `health_changed`, `stamina_changed`, `downed`.
- Items are defined in `scripts/systems/item_db.gd` (one table, easy to add to).
- Progress is saved to `user://profile.cfg` (money and stash).

The climbing and player scripts were not rewritten. Vitals reads `Player.landed`,
`Climber.grip` and `Climber.active` and writes `Climber.carried_weight` and caps
`Climber.grip`; the only change in `player.gd` is a `can_sprint` / `can_jump` hook.

## More mechanics worth trying [Suggestion]
1. **Chalk** as the first consumable: refills 35 grip on the wall. Already in the item table.
2. **Gear wear:** shoes and gloves lose durability; worn shoes slip on foot chips.
3. **Rival bounties:** Base Camp posts a bounty on an AI rival; knock them off a route and
   take their dropped bag.
4. **Beta maps:** buy "beta" (route intel) that marks a hidden cache or a rest ledge.
5. **Haul bag on a rope:** carry extra weight by hauling it from anchor to anchor instead of
   on your back. Slow but safe for big loot.
6. **Gamble crates** at Base Camp: buy a sealed crate for a random item (Rob Run style).
7. **Weather timer:** storm rolls in, holds get wet (slopers worse), so you can't stay forever.
8. **Insurance tag:** pay to tag one item; if you go down, it comes back in a few runs.

## Open choices [Ask]
- Currency name (Bolts).
- Should a long fall without dying also drop loot from the pack?
