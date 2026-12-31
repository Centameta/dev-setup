@echo off
rem Sets up a Windows machine. Starts setup.ps1, which Windows would otherwise block.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
