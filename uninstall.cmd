@echo off
rem Removes BlockNudge from the Enshrouded game folder (POWRPROF.dll and BlockNudge.ini; logs
rem are kept). Double-click it, or run it from a terminal.
call "%~dp0install.cmd" -Uninstall %*
