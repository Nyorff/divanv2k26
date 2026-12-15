@echo off
cd /d "%~dp0"
del /q "override.cfg"
if exist "override.cfg.old" ren "override.cfg.old" "override.cfg"
echo Mod removed.
pause
