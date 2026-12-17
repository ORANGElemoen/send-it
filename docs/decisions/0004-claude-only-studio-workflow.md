# 0004: Claude-only studio workflow
Date: 2026-12-15
Status: Accepted
Decided by: Orange

## Decision
Planning, building and reviewing all run on Claude (Pro): the project chat plans, one thread per
task builds, and a fresh Claude session reviews every PR. Orange playtests and merges.
The loop is described in `docs/workflow.md`.

## Why
Orange considered ChatGPT as architect and reviewer, but is on ChatGPT Free, which does not
include Codex Cloud (automatic PR review, cloud tasks). A fresh Claude session gives an
independent review at no extra cost.

## Consequences
ChatGPT Free stays an optional sounding board with no integration. If Orange later gets
ChatGPT Plus, Codex automatic review can be switched on and an `AGENTS.md` added without
changing the rest of the loop.
