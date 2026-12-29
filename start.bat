@echo off
title Support Tickets - Launcher
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\start.ps1" %*
if errorlevel 1 (
    echo.
    echo Something went wrong. Read the message above.
    pause
)
