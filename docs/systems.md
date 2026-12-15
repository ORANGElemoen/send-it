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
| **Stash** (at Base Camp) | 60 slots | Never |

- Items stack (chalk x3). Every item has a weight, a value and a kind: valuable, gear,
  consumable, quest.
- **Weight ties into climbing:** pack weight is the climber's `carried_weight`, so every kg
  adds 4% grip drain (existing rule). It also makes stamina drain faster on the ground, and
  over `heavy_pack_kg` (18 kg) you can't sprint.
- Loot boxes on the wall go into the pack. If the pack is full they stay on the wall.
- **Extract** (reach the summit): the pack is moved to the stash and the run's value is counted.
- **Go down** (health hits 0): the pack is lost; the chalk pouch and stash are safe.
  The pack drops where you fell (`Inventory.pack_dropped(items, where)`) so AI rivals or later
  players can loot it. Confirmed by Orange (15 Dec). Starting again with R mid-run counts as
  abandoning the pack.
- Press **I** (or B) for the inventory screen: pack, pouch, stash, weight bar, money.
  Click an item to use it (food, bandage, chalk) or move it between pack, pouch and stash
  (stash only while not on an expedition).

## Health [Built]
- 100 HP. Lost on hard landings (`fall_damage_per_m` per metre over `hard_landing_m`) and to
  combat hits **on the ground or on ledges**. On the wall, hits drain grip instead (the
  combat rule Orange chose).
- Below 30% you are **injured**: stamina comes back at half speed and grip max is lower,
  so you climb weaker until you heal.
- Healing: bandages and first-aid kits from the inventory, and a full heal at Base Camp.
- 0 HP: you go down, lose the pack, and wake up at Base Camp.

## Stamina [Built]
- 100 points. Drains while sprinting, jumping and climbing (slowly, `climb_stamina_per_sec`),
  faster with a heavy pack. Comes back while walking or standing, after a short pause.
- **Stamina caps grip:** the lower your stamina, the less grip you can recover, down to
  `grip_cap_at_zero_stamina` (50%). Resting on a ledge refills grip only as far as your legs
  allow. Long climbs without a proper rest get harder, and food matters.
- At 0 stamina you can't sprint or jump until it's back above 20%.

## How the meters talk to each other
```
pack weight --> grip drain (+4%/kg)   --> slip --> fall --> health damage
pack weight --> stamina drain         --> stamina caps grip recovery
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
