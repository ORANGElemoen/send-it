# How we work: the VERTEX studio loop

Orange is the creative director and the only person who merges. Claude fills three roles,
each in its own session so they don't share assumptions:

| Role | Where it runs | Job |
|---|---|---|
| Architect | Claude project chat | Plans features, breaks them into task issues, keeps the docs honest |
| Builder | One Claude thread per task | Codes, runs the smoke test, opens a PR with a report |
| Reviewer | A fresh Claude session per PR | Checks the diff against the task, the GDD and the decisions; posts findings |

ChatGPT (free) is an optional sounding board: Orange can paste a design question into it.
Nothing in this loop depends on it, and anything it suggests only counts once it lands in a doc.

## The loop
1. **Task.** The architect writes a GitHub issue with the *Task* template: goal, acceptance
   criteria, how to test, out of scope. One task = one PR.
2. **Check first.** Before coding, the builder reads the issue, `docs/gdd.md` and
   `docs/decisions/`. If the task conflicts with them, the builder comments on the issue,
   adds the `needs-decision` label and stops until Orange decides.
3. **Build.** Branch per task, small diff, smoke test must pass
   (`godot --headless --path . --script res://tests/smoke_test.gd`).
4. **Report.** The builder opens a PR with the PR template: what changed, test output,
   **deviations** from the issue (and why), and exactly what Orange should try when playing.
5. **Fresh review.** The builder runs the `fresh-review` skill in a *new* subagent, which has
   none of the builder's context. It posts its findings on the PR.
6. **Answer the review.** The builder replies to every finding with "fixed in <commit>" or
   "not fixing, because ...". A review is advice, not an order.
7. **Decide.** Orange plays the build and merges, or sends it back with a comment.

## Sources of truth
The repo is the only memory every session shares. A decision made in a chat counts only once
it is written here.

| File | Holds | Changed by |
|---|---|---|
| `docs/gdd.md` | The vision: what VERTEX is and what is fun | Orange approves every change |
| `docs/decisions/NNNN-*.md` | One short record per decision; never edited, only superseded | Any session proposes in a PR, Orange merges |
| `CLAUDE.md` | Conventions and commands for every Claude session | Builder, in the PR that changes them |
| `tuning/tuning.tres` | Every feel number | Builder; Orange tunes in game (F1) |

When two documents disagree, the newest merged decision record wins. Fix the older document
in the same PR that notices the conflict.

## Limits to respect
- Claude Pro usage is shared by every session: one task thread at a time, keep reviews to the diff.
- No session merges, pushes to `main`, or changes repo settings. Orange does those.
