@echo off
REM ==============================================
REM  WoW Addon Build Script Launcher
REM  Ejecuta buildRelease.ps1 ignorando ExecutionPolicy
REM ==============================================

REM Obtener la carpeta donde está este BAT
set SCRIPT_DIR=%~dp0

REM ==============================================
REM EJECUCION NORMAL (recomendado)
REM ==============================================

powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%buildRelease.ps1"

REM ==============================================
REM OPCIONES ADICIONALES
REM ==============================================

REM --- Incluir timestamp en el nombre del ZIP ---
REM Resultado ejemplo:
REM TooltipExtraData-1.1.1-20260306-164512.zip
REM
REM powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%buildRelease.ps1" -IncludeTimestamp

REM --- Abrir automáticamente la carpeta dist ---
REM
REM powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%buildRelease.ps1" -OpenDistFolder

REM --- Mantener la carpeta temporal __build ---
REM útil para depuración
REM
REM powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%buildRelease.ps1" -NoClean

REM --- Usar nombre de addon manualmente ---
REM útil si tienes múltiples .toc
REM
REM powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%buildRelease.ps1" -AddonName "TooltipExtraData"

REM --- Combinar múltiples opciones ---
REM ejemplo:
REM
REM powershell -ExecutionPolicy Bypass -File "%SCRIPT_DIR%buildRelease.ps1" -IncludeTimestamp -OpenDistFolder

pause
