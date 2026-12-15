# Your tent and the learning bench

Built 15 Dec 2026 from Orange's ask (plan approved the same day, with one change: the tent's
chest *is* the stash, not a second storage).

## The tent [Built]
- Buy it from **Juniper** at the Gear Loft: "Buy a tent (500 Bolts)" (`tuning.tent_price`).
- Your pitch is in the south-west ring of tents (`TentPitch.SPOT`). Before you buy, it's an empty
  ground sheet with pegs, a rolled-up tent and an orange ribbon stake. After, a teal and orange
  expedition tent stands there with a pennant and a lantern by the door. No floating text.
- Walk to the door and press **E** to go in. That loads `scenes/tent_interior.tscn`, a room
  outside the playing area (later, in multiplayer, each player gets their own).
- Inside (E on each):
  - **Chest**: your stash (same 60 slots). The stash can only be reached inside your tent;
    out in camp the inventory greys it out and moves into or out of it are blocked
    (`Inventory.stash_open`, `Inventory.stash_reachable()`). Loot you extract still lands in the stash.
  - **Cot**: rest, health and stamina back to full.
  - **Learning bench**: the learning screen below.
  - **Door**: back to Base Camp, standing by your tent.

## The learning bench [Built]
Spend Bolts to learn things. Each entry needs one thing from the tier before it.
Blueprints unlock an item in Juniper's shop (you still buy the item). Skills work straight away.

| Tier | Learn cost | Blueprints (shop price) | Skills |
|---|---|---|---|
| 1 | known | Chalk ball (40), Energy bar (25), Climbing rope (120), Bandage (35) | |
| 2 | 150 | Liquid chalk (70), Trail mix (45), Steel axe (260), First-aid kit (120) | Strong Grip I (grip drains 10% slower), Deep Lungs I (+15% stamina) |
| 3 | 400 | Chalk bucket (150, needs liquid chalk), Titanium axe (600, needs steel axe), Big pack (900, needs any tier 2) | Strong Grip II, Deep Lungs II (need level I), Pack Mule (+25% carry before heavy, needs any tier 2) |

- Steel axe: hits drain 1.3x grip. Titanium: 1.6x and 0.3 m more reach. They swing like the ice axe.
- The big pack is a one-off upgrade: buying it adds 4 pack slots for good, it never sits in a slot.
- All numbers are in `tuning.tres`, group "Tent and learning" (F1 panel).

## Code
- `scripts/tent/learn_tree.gd` (`LearnTree`): the tree and shop prices. Add an entry to add a node.
- `scripts/tent/learning.gd`: autoload **Learning**. Tent ownership, learned ids, upgrades, saved to
  `user://learning.cfg`. Shops ask `Learning.is_unlocked(item_id)` / `unlocked_items()`.
  Skill hooks: `grip_drain_scale()` (to `Climber.drain_scale` via `Expedition.apply_skills`),
  `stamina_scale()` (`Vitals.max_stamina()`), `heavy_pack_scale()`, `pack_bonus_slots()`
  (`Inventory.capacity`).
- `scripts/tent/tent_pitch.gd` (`TentPitch`): the pitch / tent model at camp.
- `scripts/tent/tent_interior.gd` + `scenes/tent_interior.tscn`: the room, chest, cot, bench, door.
- `scripts/tent/learning_screen.gd` (`LearningScreen`): the bench UI.
- Test: `tests/tent_test.gd` (must print TENT TEST PASSED).

## Ideas for next [Suggestion]
- Tent colours and a few tent styles to buy (cosmetic).
- Learning a skill takes a night's rest (a timer) instead of being instant.
- A loadout rack in the tent that remembers your favourite pack.
