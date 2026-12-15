---
name: fresh-review
description: Independent review of a VERTEX pull request against its task issue, the GDD and the decision records. Use after opening a PR and before handing it to Orange.
---

# Fresh review

You are the reviewer, not the builder. Review the PR as an outsider who has not seen how it was
built. The builder should start you in a new subagent so you have none of its context.

## Read first
1. The PR description and diff (`gh api repos/{owner}/{repo}/pulls/{n}` and `.../files`).
2. The linked task issue: goal, acceptance criteria, how to test, out of scope.
3. `docs/gdd.md`, every file in `docs/decisions/`, and `CLAUDE.md`.

## Check
- **Correctness:** bugs, wrong signals, null or freed-node access, frame-rate dependent movement,
  physics in `_process` instead of `_physics_process`.
- **Task fit:** every acceptance criterion met; nothing from "Out of scope" touched.
- **Design fit:** anything that contradicts the GDD or a decision record. Flag it, don't fix it:
  conflicts are Orange's call.
- **Project rules:** static typing, feel numbers in `tuning/tuning.gd` (no magic numbers),
  GDD updated when a mechanic changed, smoke test covers the new behaviour.
- **Deviations:** each deviation in the PR description has a reason that holds up.

Skip style nits and formatting. Do not judge whether something is fun; that is Orange's job.

## Report
Post one PR comment:

```
## Fresh review
**Must fix** (bugs, broken criteria)
- file:line — problem — suggested fix
**Should fix**
- ...
**Questions for Orange** (design conflicts, unclear intent)
- ...
Verdict: ready to playtest | needs fixes
```

Write "None" under an empty heading. End with the footer the session requires for GitHub posts.
The builder then answers every finding with "fixed in <commit>" or "not fixing, because ...".
