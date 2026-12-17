# VERTEX gameplay audit (16 Dec 2026, commit 1357d3a)

Scope: climbing, pitons, items, inventory, shop, quests, saves, day-night, HUD, loading, death/extraction loop.
Method: three read-only code reviews plus the full headless test suite. Test results are at the bottom.
Not covered here (other threads): shuttle, rival AI, world prop placement, sounds (sound gaps are only noted).

## HIGH
1. Ice axe can leave belt slot 0 via a reorder or swap (inventory.gd move_to_slot). Guards check slot index, not item id. Fix: guard by id.
2. Dying outside an expedition (tutorial, after extraction) wipes pack and belt (inventory.lose_pack, vitals_hud.gd:60). Fix: no-op when not in_expedition.
3. death_bag, retry_kit_pending, kit_outstanding are never reset on New Run / slot load, so an old bag spawns in a fresh run and free kits carry over.
4. Juniper sells a second climbing_axe for 150 Bolts, deleted on next load, cannot be sold back. Fix: remove from shop.
5. Pack full: recovered piton and picked-up loot are destroyed but still count (climber.gd:366-375, 715-722). Fix: check room first.

## MEDIUM
6. Death bag contains the always-owned ice axe (inventory.gd:842) and gives a duplicate on recovery.
7. Deleting the current save slot makes autosave recreate it as "Autosave".
8. DayNight.hour and Headlamp.charge survive New Run / slot loads and are not saved.
9. "/" restart destroys a live pack without confirmation (B asks).
10. Loading screen can stay stuck after a superseded go() (_building never reset); pause menu can open over loading.
11. Quest reward items silently lost when the pack is full while money is paid.
12. Headlamp and batteries cannot be bought although the toast says so.
13. liquid_chalk, chalk_bucket, trail_mix, summit_ration play no use sound (sound thread owns audio; reported to coordinator).
14. A failed wall catch (grip falls to 0 in try_grab) stops the player dead in the air and resets fall damage.
15. Player.teleport while climbing is undone next frame (climber rewrites position).
16. Mantle can be cancelled with C mid-pull-up; piton catch ignores geometry; Vitals does heavy per-tick work at 120 Hz; _check_top scans a group every frame; shop upgrade purchases skip profile save.
17. Player can "send" while downed (_check_top has no is_downed check).

## LOW
Negative counts in buy_item/sell_item; remove_item does not emit equipped_changed; sell_slot ignores stash reachability; non-atomic writes for slot copies and several cfg files; pause "Ride back" in tutorial does not mark tutorial done; hard-coded numbers in climber.gd (list below); capsule mismatch in _standable; null guards in Player._anim and CameraRig._player.

Hard-coded numbers in climber.gd that belong in tuning: fall-catch thresholds (3, 8), clamps (3, 2), piton cooldown 700 ms, second hammer 0.22 s, piton grip margins (3, 4), loot radii (0.85, 1.3, 1.0), pump shake amplitudes.

## Items without their own model or icon
LootModel falls back to the generic bag for flares, pistol, rifle, pistol_ammo, rifle_ammo. No item_icons png for flares, pistol, rifle, pistol_ammo, rifle_ammo (svg icons exist). `flashlight` is dead data.

## Verified OK
Death while climbing releases the wall. Quest hand-in is single-claim. Profile writes are atomic with .bak. Use effects handled for every item. Pack tiers and shoes consistent. Hold registry cleans on exit.

## Status (17 Dec)
Fixed in PR 80: axe lock, death bag excludes axe, bag/kit reset on new run, dying outside an expedition keeps your pack, full-pack loot and piton loss, second axe in shop, lamp gear in shop.
Fixed in audit fixes 2: deleted slot stays deleted, day clock and lamp reset on new run/load, loading screen stuck state, no pause menu over loading, teleport releases the wall, no C-drop mid-mantle, no "send" while downed, "/" asks before abandoning a live pack, quest rewards overflow to the stash, Bolts spent on bench/tent/upgrades are saved at once, climb economy test resets per wall (the Shelf Route "failure" was chalk used up on earlier walls).
Still open (low risk or design calls): failed wall catch stops dead in the air, Vitals per-tick cost at 120 Hz, piton catch ignores geometry, hard-coded climber numbers, non-atomic slot copies, five items use the generic bag model and svg icons, four consumables are silent (sound thread).

## Test suite (all pass on the fix branch, 17 Dec)
audio, audit_fixes, base_camp, boost, branding, climb_economy, combat, day_night, gear, interact, inventory, loading, loop, mountain_climb, piton, save_slots, shuttle, smoke, systems, tent, trader, tutorial, ui, world_map.
