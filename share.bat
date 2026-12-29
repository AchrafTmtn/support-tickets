@echo off
title Support Tickets - Share on the internet
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\share.ps1" %*
if errorlevel 1 (
    echo.
    echo Something went wrong. Read the message above.
    pause
)
