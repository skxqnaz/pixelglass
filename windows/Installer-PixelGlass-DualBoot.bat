@echo off
title PixelGlass - Assistant de dual-boot
rem --- Double-clique ce fichier. Il demande les droits admin puis lance l'assistant. ---

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Demande des droits administrateur...
    powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath '%~f0'"
    exit /b
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0pixelglass-dualboot.ps1"
