# VERTEX: project context

Short identity sheet. The master plan is `VERTEX_MASTER_DEVELOPMENT_PLAN.md`; design is in `docs/gdd.md`.

- **Game:** VERTEX (working title; repo name `send-it`). Stylised 3D rock-climbing extraction game in a warm sandstone canyon.
- **Engine:** Godot 4.8, GDScript only, GL Compatibility renderer, physics at 120 Hz. Do not upgrade without Orange's approval.
- **Mode:** single-player vs AI rivals. Multiplayer is deliberately deferred (master plan section 10).
- **Owner:** Orange (creative director, plays every build, decides what is fun and cuts scope).
- **Scope rules:** free assets only (CC0/MIT), hobby build started 15 Dec 2026, vertical slice before any expansion.
- **Branches:** work lands on `claude/project-thread-h03dyl` (the integration branch); `main` is old and behind. Feature branches, small draft PRs, Orange reviews and merges.
- **Art direction:** stylised warm sandstone palette, character "Canyon Scout" (teal clothes, orange gear, yellow helmet). See `docs/character.md`.
- **Economy and death rules (confirmed):** currency is Bolts; dying drops the pack, the 2-slot chalk pouch and the Base Camp stash are safe.
- **Key docs:** `docs/gdd.md` (design), `docs/systems.md`, `docs/combat.md`, `docs/base_camp.md`, `docs/tent.md`, `docs/tutorial.md`, `docs/character.md`, `docs/assets.md`, `CREDITS.md`.
- **Working docs (this set):** `VERTEX_DEVELOPMENT_AUDIT.md`, `DEVELOPMENT_STATUS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `KNOWN_ISSUES.md`, `CHANGELOG.md`.
- **Commands:** see `CLAUDE.md` (import, run each test in `tests/`, play).
