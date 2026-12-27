@echo off
setlocal
title JobConnect test inbox
set "MAILPIT=%LOCALAPPDATA%\JobConnect\Mailpit\mailpit.exe"
if not exist "%MAILPIT%" (
    echo Install Mailpit in "%LOCALAPPDATA%\JobConnect\Mailpit" first. See the project README.
    pause
    exit /b 1
)
echo Keep this window open while you test password resets.
echo Open http://127.0.0.1:8025/ to read your local test emails.
"%MAILPIT%" --listen 127.0.0.1:8025 --smtp 127.0.0.1:1025 --allowed-hosts 127.0.0.1,localhost --label JobConnect --max-age 1h --max 30 --disable-version-check --block-remote-css-and-fonts --smtp-disable-rdns
if errorlevel 1 (
    echo If the inbox is already running, use http://127.0.0.1:8025/
    pause
)
