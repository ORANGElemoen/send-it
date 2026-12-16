# VERTEX: changelog

## 16 Dec 2026: climbing difficulty pass (PR 1 of plan C)
- Why: Orange playtested the Windows build, found climbing too easy and the loop loose. Diagnosis: grip never ran out (rest ledge every 8 m refilled 35/s, hanging on jugs refilled 8/s, holds 0.34 to 0.5 m apart).
- Tuning: `climb_drain_per_sec` 8 to 9, `jug_rest_per_sec` 8 to 3, `ledge_recover_per_sec` 35 to 25.
- Routes: hand holds sparser per grade (0.38 / 0.5 / 0.58 m), rest jugs come as a pair every 6 / 9 / 12 m instead of one jug every 6 m.
- New: yellow loose holds (`Hold.Type.LOOSE`, group "Loose holds" in Tuning). They crumble about 1.1 s after a hand takes them, cost 10 grip, and grow back after 30 s. 8% of hand holds on grade 2 routes, 16% on grade 3.
- New test `tests/climb_economy_test.gd`: a steady bot tops every wall, the hardest walls use most of the grip, and loose holds crumble and regrow. Steady-bot lowest grip: Extraction Tower 19 (was 29), High Wall 14 (was 16), Summit Headwall 18 (was 32).
- Caves: the Dark Pitch face was 8 m wide, which made its route wander twice as steeply, so the steady bot ran out of grip; it is 4 m wide now with rest ledges every 6 m.
- Research reports behind the plan: `loop-research/` in the project files.

## 16 Dec 2026: master plan audit
- Added `VERTEX_MASTER_DEVELOPMENT_PLAN.md`, `PROJECT_CONTEXT.md`, `VERTEX_DEVELOPMENT_AUDIT.md`, `DEVELOPMENT_STATUS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `KNOWN_ISSUES.md` and this file.
- No code changed. Audit ran all 11 tests: 10 pass, `tutorial_test` fails.

- Same day, merged separately (not part of this PR): PR 25 tutorial follows the new combat controls and its test passes; PR 26 restart moves from R to `/`, tuning panel opens with F1, backtick or Tab, Sonniss WAVs re-encoded to 16-bit PCM; `update_vertex.bat` added.
- Docs updated to match; after the merge, tutorial, audio and ui tests re-run and pass.

Earlier history is in git (`git log`) and in the PR list of ORANGElemoen/send-it.
