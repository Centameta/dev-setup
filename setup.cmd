@echo off
rem Sets up a Windows machine. Starts setup.ps1, which Windows would otherwise block.
rem PSModulePath is cleared because PowerShell 7 sets one that this older version cannot use.
setlocal
set "PSModulePath="
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
