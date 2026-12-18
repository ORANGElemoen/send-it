# Rivals, loot containers and race challenges

## Two kinds of rival
- **Waiting at a wall** (`RivalBot` in `CombatWorld.bots`): one at the start wall and one at the foot of
  every route. They stand still until you **challenge them to a race** (E, see below), then climb and throw
  rocks down at you. (`needs_challenge`; the open exit's rival still races you on its own.)
- **Roamers** (`CombatWorld.roamers`, tuning group "Roaming rivals"): walk the whole map with a
  `RivalBrain`. They walk to the nearest chest, crate, backpack or gun nobody has taken and rummage
  through it, equip the best gun they find (rifle > pistol > flare pistol) with its rounds, and attack
  you on sight: a gun if they have rounds (they aim for `rival_aim_sec` first, fire slower than you
  and miss more with distance), thrown rocks if not. A dead roamer drops its pack, including the gun
  it looted, in a backpack you can loot. Roamers far from you sleep to save physics time.

## Why the rivals vanished
`CombatWorld` made the rivals one frame after the scene started, but behind the loading screen the
routes are built a few frames later, so only the start wall's rival existed. It now waits for the world
(`_wait_for_world`) before adding rivals, loot and roamers.

## Loot containers (`scripts/systems/loot_container.gd`)
Chest (supplies, Bolts, sometimes a flare pistol), supply crate (always a gun with ammo) and abandoned
backpack (a bit of everything, rarely a pistol). E opens it next to your inventory, hold E takes all.
Placed with a fixed seed: a chest and a backpack near the start, one beside every route foot, and
`loot_containers` more over the map (better tiers higher up). Emptied ones go dark and refill after
`loot_respawn_sec`. Rivals take from the same containers, so being first matters.

## Race challenge
Walk up to a waiting rival, press E ("Challenge to a race"). Countdown (`duel_countdown_sec`), then
both climb; first to the top wins `duel_bonus_bolts` and the quest event `duel_won` ("Prove It", from
Old Mags). Climbing before GO is a false start (the countdown restarts). The tower rival races you on
its own (the existing Race Day bonus), so it has no challenge prompt.

### Multiplayer later
`RaceChallenge` only knows `Climber`s, not who steers them. The plan: a challenge is a request from
one climber to another at a route foot. An AI rival accepts at once; a human gets an accept/decline
prompt. The host owns the countdown and the finish check, so nobody can cheat their own timer. Swapping
a `RivalBot` for a networked player changes who steers a climber, nothing in the race rules.

## Hit registration on roamers
Bullets used to be blocked for 2 s after any landing of more than 1 m ("grace"), and roamers hop and step
off ledges all the time, so shots seemed to do nothing. Roamers only get grace for drops over 3 m now
(`Combat.ROAMER_MIN_FALL_FOR_GRACE`).

## Exit guards [17 Dec]
Once the storm warning shows (60 s before the storm starts), `CombatWorld` sends `rival_exit_guards` (2) living roamers that are over 120 m from you to the foot of the open exit tower (`assign_exit_guards`), arms them with a pistol if they have none, and tells you "Armed climbers are gathering at the exit". Their `RivalBrain.guard_home` keeps them wandering within `rival_exit_guard_radius` (26 m) of it and off the loot; they fight on sight like any roamer, so the pad is contested while you hold it for the extraction countdown. Test: `tests/exit_guards_test.gd`.
