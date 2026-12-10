@echo off
REM ============================================================
REM  sync-references.bat - Sync V5/specs/ docs to every Skill's references/
REM  Double-click to run. After editing specs docs, double-click once.
REM ============================================================
setlocal enabledelayedexpansion

REM Locate script directory (V5/)
set "SCRIPT_DIR=%~dp0"
if "%SCRIPT_DIR:~-1%"=="\" set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"

set "SPECS_DIR=%SCRIPT_DIR%\specs"
set "SKILLS_DIR=%SCRIPT_DIR%\skills"

if not exist "%SPECS_DIR%" (
    echo [ERROR] specs dir not found: %SPECS_DIR%
    pause
    exit /b 1
)
if not exist "%SKILLS_DIR%" (
    echo [ERROR] skills dir not found: %SKILLS_DIR%
    pause
    exit /b 1
)

echo === Sync reference docs ===
echo Source: %SPECS_DIR%
echo.

set /a SKILL_COUNT=0

REM Build a static list of all SKILL.md files first (snapshot),
REM so creating references/ dirs does not affect iteration.
set "LIST_FILE=%TEMP%\sync_refs_skills.txt"
dir /s /b "%SKILLS_DIR%\SKILL.md" > "%LIST_FILE%" 2>nul

for /f "usebackq delims=" %%F in ("%LIST_FILE%") do (
    set "SKILL_DIR=%%~dpF"
    if "!SKILL_DIR:~-1!"=="\" set "SKILL_DIR=!SKILL_DIR:~0,-1!"
    set "REF_DIR=!SKILL_DIR!\references"

    if not exist "!REF_DIR!" mkdir "!REF_DIR!"

    for %%S in ("%SPECS_DIR%\*.md") do (
        copy /y "%%S" "!REF_DIR!\" >nul
    )

    set "REL=!SKILL_DIR:%SKILLS_DIR%\=!"
    echo   [OK] !REL!\references\
    set /a SKILL_COUNT+=1
)

del "%LIST_FILE%" >nul 2>nul

echo.
echo Done: synced !SKILL_COUNT! skills.
echo Tip: if you add a new Skill, just double-click this script again.
echo.
pause
endlocal
