# VERTEX: changelog

## 16 Dec 2026: Windows export preset (P6-1)
- Added `export_presets.cfg`: "Windows Desktop", x86_64, release, PCK embedded in one `VERTEX.exe` (output `build/windows/`, git-ignored). Excludes tests, tools, docs, markdown, `.bat` and `.uid` files. No engine upgrade, no plugins.
- Debug panel Save button explains itself instead of failing when run from a build (`res://` is read-only there).
- Tested in the cloud with Godot 4.8 templates: export succeeds with no errors (exe 222 MB, pack 117 MB); the same pack loaded with `--main-pack` runs boot, menu, Base Camp, canyon, Getting Started and tent scenes headless with no script or resource errors. Orange then launched the exe on his Windows laptop and playtested it: it went well. Not checked in detail: audio and frame rate in the build, exe icon (needs rcedit/Windows).

## 16 Dec 2026: master plan audit
- Added `VERTEX_MASTER_DEVELOPMENT_PLAN.md`, `PROJECT_CONTEXT.md`, `VERTEX_DEVELOPMENT_AUDIT.md`, `DEVELOPMENT_STATUS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `KNOWN_ISSUES.md` and this file.
- No code changed. Audit ran all 11 tests: 10 pass, `tutorial_test` fails.

- Same day, merged separately (not part of this PR): PR 25 tutorial follows the new combat controls and its test passes; PR 26 restart moves from R to `/`, tuning panel opens with F1, backtick or Tab, Sonniss WAVs re-encoded to 16-bit PCM; `update_vertex.bat` added.
- Docs updated to match; after the merge, tutorial, audio and ui tests re-run and pass.

Earlier history is in git (`git log`) and in the PR list of ORANGElemoen/send-it.
