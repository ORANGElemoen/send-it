# VERTEX: changelog

## 16 Dec 2026: logo placement fixes (Orange's playtest)
- Truck: the logo was floating 0.3 m off the side (the bed side is not where the model's bounding box says). Measured the door skin with rays (flat at 1.14 m out) and put the logo on both cab doors, 0.7 m, mid-truck.
- Getting Started: the painted wall panel is now a wooden notice board (posts, frame, little roof) with the logo on it, standing in front of the wall beside the route.

## 16 Dec 2026: VERTEX logo around the game
- New `VertexLogo` helper (`scripts/branding/vertex_logo.gd`) and `assets/branding/vertex_logo_cutout.png` (Orange's logo with the dark background removed so it can sit on surfaces; the original `vertex_logo.png` is kept). Rule: the logo only goes on a real surface, never floating.
- Main menu: logo beside the VERTEX title; it stays up on the loading screen (only the buttons give way to the loading bar).
- Base Camp: logo on both sides of the Canyon Shuttle's bed, painted on the back of the route board, and on the right-hand slope of every A-frame tent.
- Every climbing route (`ClimbFace`, so all stages): a small steel plate with the logo bolted beside the start tape. Getting Started: a notice board with the logo beside the practice route, and the logo on the van's rear doors.
- Fix: the Base Camp shuttle truck floated 0.57 m above the road (`TRUCK_LIFT` 0.3 was applied on top of a model whose origin is already at the tyres). Now 0, checked by the new test.
- New `tests/branding_test.gd` (menu logo, truck on ground, logo counts and heights). Base Camp and tent tests pass on this branch.

## 16 Dec 2026: game icon and version 0.1.0
- New icon (`icon.png`, `icon.ico`) cropped from Orange's `Vertex_logo.png` (orange mountain with an ice axe); replaces `icon.svg`. The exe now carries it, plus version 0.1.0.0, product name and description (`export_presets.cfg`, `modify_resources=true`, done with rcedit under wine in the cloud; on Windows set Editor Settings > Export > Windows > rcedit).
- Version lives in `project.godot` (`config/version="0.1.0"`); the main menu shows "v0.1.0 prototype" bottom right. Bump it there for each build.
- `tutorial_test` checks the menu version label. Exe resources checked with pefile (icon, version strings present). Not checked: how the icon looks in Windows Explorer or the taskbar.

## 16 Dec 2026: Windows export preset (P6-1)
- Added `export_presets.cfg`: "Windows Desktop", x86_64, release, PCK embedded in one `VERTEX.exe` (output `build/windows/`, git-ignored). Excludes tests, tools, docs, markdown, `.bat` and `.uid` files. No engine upgrade, no plugins.
- Debug panel Save button explains itself instead of failing when run from a build (`res://` is read-only there).
- Tested in the cloud with Godot 4.8 templates: export succeeds with no errors (exe 222 MB, pack 117 MB); the same pack loaded with `--main-pack` runs boot, menu, Base Camp, canyon, Getting Started and tent scenes headless with no script or resource errors. Orange then launched the exe on the Windows laptop and playtested it: it went well. Not checked in detail: audio and frame rate in the build, exe icon (needs rcedit/Windows).

## 16 Dec 2026: master plan audit
- Added `VERTEX_MASTER_DEVELOPMENT_PLAN.md`, `PROJECT_CONTEXT.md`, `VERTEX_DEVELOPMENT_AUDIT.md`, `DEVELOPMENT_STATUS.md`, `ROADMAP.md`, `ARCHITECTURE.md`, `KNOWN_ISSUES.md` and this file.
- No code changed. Audit ran all 11 tests: 10 pass, `tutorial_test` fails.

- Same day, merged separately (not part of this PR): PR 25 tutorial follows the new combat controls and its test passes; PR 26 restart moves from R to `/`, tuning panel opens with F1, backtick or Tab, Sonniss WAVs re-encoded to 16-bit PCM; `update_vertex.bat` added.
- Docs updated to match; after the merge, tutorial, audio and ui tests re-run and pass.

Earlier history is in git (`git log`) and in the PR list of ORANGElemoen/send-it.
