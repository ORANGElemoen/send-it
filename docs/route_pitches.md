# Route pitches

Why: grade 1-3 routes were one flat face with different hold spacing. Pitches add different
*moves*: leaping, hanging under a roof, balancing up a slab. Research notes: real overhangs shift
load to the arms (so they drain grip), slabs are about balance and small footholds, dynos are
the move where you commit to a gap. Jusant and Uncharted 4 use gaps, pitons and set-piece
ledges rather than a longer stamina bar.

## Plan strings
`ClimbFace.pitch_plan` is a list like `"kind:metres"`, bottom to top. Kinds:
- `plain` ordinary holds for the grade.
- `dyno` rest ledge at the foot, easy holds, a launch pair of jugs, then a polished band (group
  `smooth_rock`, only climbable while leaping) and the catch hold. The catch hold is
  `Tuning.dyno_reach_grade_N` from your shoulder when you stop at the band (a leap is 0.9 to 2.0).
  Grade 3 lands on a sloper.
- `roof` leans out `roof_angle_deg`; a rest ledge sits 1.9 m below it and a deep cap ledge on top.
  (Don't put a ledge right under a roof: there is no head room to mantle onto it.)
- `slab` leans back `slab_angle_deg`; sparse edges, crimps, slopers and crumbly holds, no jugs.
  A deep ledge tops it (the slab recedes, so you come up at the ledge's front edge).
Set `build_rock = true` so the face builds its own rock (one convex block per pitch). End a
route on a `plain` pitch so the top is flat.

## Files
`scripts/map/route_pitches.gd` (plan, profile, rock, holds), `climb_face.gd` (hooks),
`stage_proving_wall.gd` (test wall), `tests/pitches_test.gd`, `tools/pitch_shots.gd`.
`Climber` treats group `smooth_rock` as climbable only while leaping, and carries on up an
inside corner where a slab meets a wall. `RivalBot` leaps when it is stalled under a band.

## Natural rock
`ClimbFace.rock_natural` (on for every pitch route) tapers the rock toward the top and wraps
boulders (`RockWrap` node) round the flanks, back and skyline, with rubble at the foot. The climbing
face stays flat. The boulders are part of the cliff, so the prop-ground audit skips `RockWrap`.
Tuning: "Route pitches" > `rock_taper`.

## Expedition routes
Two grade 3 routes, each about 65 m, built only from pitches:
- **Anvil Face** (High Camp level, 0, 75, -330): two dynos in a row, two 6 m roofs with a shelf between, a slab, a final dyno.
- **Gale Overhang** (summit level, 120, 125, -420): slab, two 6 m roofs with a shelf between, two dynos in a row, a final roof.
A single 8 m roof drained more grip than the whole bar (the bot fell), so long roofs are two 6 m roofs with a rest shelf (5 m plain pitch before the second roof gives it a ledge). The test bot tops both with about 5 grip to spare. Test: `tests/pitches_test.gd -- "Anvil Face"`.
