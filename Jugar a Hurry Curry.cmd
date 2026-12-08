@echo off
cd /d "%~dp0"
node ".demo\jugar.cjs"
if errorlevel 1 pause
