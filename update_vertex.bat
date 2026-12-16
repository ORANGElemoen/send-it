@echo off
rem Double-click to get the latest VERTEX. Your own uncommitted changes are kept.
rem Runs from a temp copy, so the update can safely replace this file.
if "%~1"=="run" goto run
copy /y "%~f0" "%TEMP%\update_vertex_run.bat" >nul
"%TEMP%\update_vertex_run.bat" run "%~dp0"

:run
cd /d "%~2"
where git >nul 2>nul || (set "MSG=Git was not found on this computer." & goto fail)
set "BRANCH="
for /f "delims=" %%b in ('git branch --show-current') do set "BRANCH=%%b"
if not "%BRANCH%"=="claude/project-thread-h03dyl" (set "MSG=This folder is on branch '%BRANCH%', not the VERTEX working branch. Nothing was changed." & goto fail)
git pull --ff-only --autostash
if errorlevel 1 (set "MSG=The update did not go through. Your files were not changed. Send Claude a screenshot of this window." & goto fail)
set "CLASH="
for /f "delims=" %%f in ('git diff --name-only --diff-filter^=U') do set "CLASH=1"
if defined CLASH goto clash
echo.
echo  SUCCESS: VERTEX is up to date.
echo  In Godot: Project ^> Reload Current Project, then press F5.
goto done

:clash
rem Take the new version of the clashing files. Your edits stay saved in "git stash".
for /f "delims=" %%f in ('git diff --name-only --diff-filter^=U') do git checkout -q HEAD -- "%%f"
echo.
echo  UPDATED, but some of your own edits clashed with the new version.
echo  The game now has the new version. Your edits are saved, not lost.
echo  Tell Claude so they can be put back.
goto done

:fail
echo.
echo  ERROR: %MSG%

:done
echo.
pause
exit
