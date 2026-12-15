# VERTEX: combat design

Status: **Orange chose Option B** (15 Dec 2026). Labels as in `gdd.md`:
**[Brief]** from the concept brief, **[Suggestion]** Claude's proposal, **[Built]** in the prototype.

## What the brief asks for [Brief]
- Optional weapons in the loadout; ranged or close-range combat "in suitable areas".
- Ambushes at loot spots and route chokepoints, stealing from defeated players.
- Route interference and gear sabotage (cutting ropes) only if it stays fair.
- High-risk fights on exposed ledges where positioning matters.
- No cheap deaths, no spawn camping, no griefing that makes climbing unfun.
- Prototype is solo vs AI rivals first; multiplayer later.

## The one rule that makes it a climbing game [Suggestion]
**On the wall, you don't lose health, you lose grip.** Every hit on a climber drains grip
(and an ice axe shoves you along the wall). The gravity does the damage: a hit
is only deadly if it makes you fall, and that depends on how well you were climbing (feet on,
good holds, grip left, rope clipped). On the ground and on ledges you have normal health.

Why: it keeps combat and climbing one system instead of two, makes positioning and good
climbing your armour, and gives a fair counter to every attack (keep three points on,
rest on jugs, clip the rope, get out of the line of fire).

## Option A: Gear is the weapon (no guns)
Everything you fight with is climbing kit or the mountain itself.
- **Ice axe** (melee): on the ground a swing staggers and damages. On a wall you can
  strike a rival within reach: a big grip drain plus a shove along the wall.
- **Rocks** (thrown): pick up loose rock on ledges and the ground, throw in an arc. A hit on a
  climber drains grip and makes them flinch; on the ground it's light damage.
- **Rockfall**: loose blocks on routes that anyone above can kick loose onto climbers below.
- **Rope sabotage**: you can cut a rival's anchor, but it takes 3 seconds of standing next to
  it with a loud, visible effect, and it only removes their safety, it never drops them.
- Pros: most original, fits the brief's "climbing must not become griefing", cheap to build,
  AI rivals can use the same tools. Cons: less of the "extraction shooter" punch.

## Option B: Guns on the ground, gear on the wall (recommended)
Option A, plus a small set of guns that only work when both feet are planted.
- **Guns** (flare pistol, bolt rifle, slingshot as the starter): usable on the ground, ledges
  and summit platforms. While hanging on a wall you can't aim a gun: your hands are busy.
  Pick a stance on a ledge to shoot, and you're exposed while you do.
- **Shots on a climber** do grip damage, not health. A good climber with feet on
  survives a hit; a pumped climber on crimps may slip. Headshot or instant kill on a wall: never.
- **Wall tools** stay Option A (axe, rocks, rockfall, slow anchor cut).
- Shape of a fight: ambush at a loot ledge, a sniper on a spire covering a route, a race where
  the rival above drops rocks on you. Walls become the "safe but slow" lane, ledges the
  "strong but exposed" spots.
- Pros: keeps the extraction-shooter feel from the brief without breaking the climbing; clear
  places to fight. Cons: guns need aiming, hit feedback and AI cover behaviour, so it costs
  about a week more than A.

## Option C: Full shooter
Guns usable anywhere, one-handed pistols while hanging, normal health everywhere.
- Pros: familiar, punchy. Cons: climbing becomes a slow, helpless target state; the
  ambush-on-the-wall griefing the brief warns about becomes the best strategy; biggest build.

## Fairness rules (all options) [Suggestion]
1. No one-shot kills while climbing. Damage on the wall is grip damage only.
2. **Grace window:** after you land or catch a fall, 2 s where you can't be hit again.
3. **Hit cooldown:** after a hit, a climber can't be hit again for a moment (no stun-locking).
4. Sabotage is slow, loud and visible, and removes safety rather than killing.
5. Rivals can't start fights near the base of an extraction route (no camping the exit).
6. Loot from a defeated climber drops as a bag on the nearest ledge, so it's reachable.

## Solo vs AI rivals first [Suggestion]
- **Rival climbers** use the same climbing and combat rules. Behaviour: race for caches;
  if you're directly below them on the same route, drop a rock; if you're beside them, ice axe.
- **Ground bandit** (later, Option B only): holds a ledge near a cache, shoots at you on open
  ground, can't follow you up a wall.

## Recommendation
**Option B, built in two steps.** Step 1 is Option A's wall combat (grip damage, rocks, ice
axe, an AI rival who throws rocks down), because it tests whether fighting on a wall is fun at all.
Step 2 adds guns that only fire from a planted stance. Option A stays the fallback if the guns
don't feel good.

## Prototype [Built]
`scenes/combat_test.tscn` (open it, press F6). It's the normal test wall plus an AI rival,
built at runtime by `scripts/combat/`. It doesn't change the climbing or player scripts:
combat only uses public values (`Player.climbing`, `body_center()`, `landed`, `debug_move`;
`Climber.grip`, `velocity`), so it follows the climbing as that changes.
- `combat.gd` (`Combat`): the rules. Every hit drains the target's grip; at 0 on a wall the
  climber slips off by itself. The axe also shoves a climber along the wall. On the ground
  a hit leaves you winded (low grip), so you can't jump straight onto a wall. No hits while
  falling, for `fall_grace_sec` after a real fall, or within `hit_cooldown_sec` of the last hit.
- `player_combat.gd`: **left mouse** throw a rock, **right mouse** ice axe, **F** flare
  pistol. On the wall, throwing or swinging costs `wall_attack_grip_cost` grip. The pistol
  only fires from a planted stance (ground or a ledge, never while climbing). Aim assist locks
  on to a rival in front of you (above you on the wall). Rocks and flares refill on the ground.
- `rival_bot.gd` (`RivalBot`): a second Player + Climber steered through `debug_move`, so it
  climbs, rests on ledges and slips by the same rules as you. `rival_effort` sets its speed.
  When you're climbing below it, it shouts "ROCK!" for `rival_warn_sec`, then throws.
- `thrown_rock.gd`: ballistic rock that hits the first player it passes near and stops on rock.
- Players' capsules are moved to physics layer 2 in this scene so climbing rays (layer 1)
  don't treat the other climber as a wall.
- All numbers are in the **Combat** and **Rival** groups of `tuning.tres` (F1 panel).
- Test: `godot --headless --path . --script res://tests/combat_test.gd`.

Not yet: ground health, rivals using the pistol, loot drop on defeat, a crosshair instead of
aim assist. Known quirk: the rival reads Shift/Ctrl like you do (Player reads those keys
directly), so it sprints when you sprint on the ground.
