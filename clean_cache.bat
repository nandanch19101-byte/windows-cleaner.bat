@echo off
setlocal EnableExtensions

:: Check for Administrator privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ============================================================
echo   Windows Cache ^& Space Cleaner (Administrator Mode)
echo ============================================================
echo.

:: 1. Clear %TEMP% folder (automatic)
call :clear_dir "%TEMP%"

:: 2. Clear Recent folder (automatic)
call :clear_dir "%APPDATA%\Microsoft\Windows\Recent"

:: 3. Clear Prefetch folder (automatic)
call :clear_dir "%SystemRoot%\Prefetch"

:: 4. Recycle Bin
echo.
echo [RISK: MEDIUM] Permanently deletes all files currently in the Recycle Bin.
choice /C YN /N /M "Empty the Recycle Bin? [Y/N]: "
if errorlevel 2 (
    echo Skipping Recycle Bin.
) else (
    echo Emptying Recycle Bin...
    powershell -NoProfile -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue"
)

:: 5. System Temp
echo.
echo [RISK: LOW] Safe. Clears Windows service/installer temp files; skips files in use.
choice /C YN /N /M "Clear System Temp (%SystemRoot%\Temp)? [Y/N]: "
if errorlevel 2 (
    echo Skipping System Temp.
) else (
    call :clear_dir "%SystemRoot%\Temp"
)

:: 6. Windows Error Reporting & Crash Dumps
echo.
echo [RISK: LOW] Safe. Only removes crash logs and memory dumps used for debugging.
choice /C YN /N /M "Clear Windows Error Reporting and Crash Dumps? [Y/N]: "
if errorlevel 2 (
    echo Skipping Error Reporting and Crash Dumps.
) else (
    call :clear_dir "%ProgramData%\Microsoft\Windows\WER"
    call :clear_dir "%LocalAppData%\CrashDumps"
)

:: 7. DirectX Shader Cache
echo.
echo [RISK: LOW] Safe. Apps and games rebuild shader caches automatically as needed.
choice /C YN /N /M "Clear DirectX Shader Cache (%LocalAppData%\D3DSCache)? [Y/N]: "
if errorlevel 2 (
    echo Skipping DirectX Shader Cache.
) else (
    call :clear_dir "%LocalAppData%\D3DSCache"
)

:: 8. Windows Update Download Cache
echo.
echo [RISK: LOW-MEDIUM] Temporarily stops Windows Update; pending updates will re-download.
choice /C YN /N /M "Clear Windows Update Download Cache? [Y/N]: "
if errorlevel 2 (
    echo Skipping Windows Update Download Cache.
) else (
    echo Stopping Windows Update services...
    net stop wuauserv >nul 2>&1
    net stop bits >nul 2>&1
    call :clear_dir "%SystemRoot%\SoftwareDistribution\Download"
    echo Restarting Windows Update services...
    net start bits >nul 2>&1
    net start wuauserv >nul 2>&1
)

:: 9. Delivery Optimization Cache
echo.
echo [RISK: LOW] Safe. Clears cached P2P Windows Update and Store download files.
choice /C YN /N /M "Clear Delivery Optimization Cache? [Y/N]: "
if errorlevel 2 (
    echo Skipping Delivery Optimization Cache.
) else (
    echo Clearing Delivery Optimization Cache...
    powershell -NoProfile -Command "Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue"
)

:: 10. DISM Component Store Cleanup
echo.
echo [RISK: LOW-MEDIUM] Removes superseded update backups (cannot uninstall prior updates). Takes 1-3 mins.
choice /C YN /N /M "Run DISM Component Store Cleanup? [Y/N]: "
if errorlevel 2 (
    echo Skipping DISM Component Store Cleanup.
) else (
    echo Running DISM cleanup...
    dism /Online /Cleanup-Image /StartComponentCleanup
)

:: 11. Windows Disk Cleanup
echo.
echo [RISK: LOW] Safe. Opens Windows Disk Cleanup utility for additional system cleanup.
choice /C YN /N /M "Launch Windows Disk Cleanup (cleanmgr)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Windows Disk Cleanup.
) else (
    echo Launching Disk Cleanup...
    start "" cleanmgr
)

:: 12. Developer Tool Caches (pip, npm, pnpm)
echo.
echo [RISK: LOW] Safe. Clears local package download caches (skips tools not installed).
choice /C YN /N /M "Clear Developer Tool Caches (pip, npm, pnpm)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Developer Tool Caches.
) else (
    where pip >nul 2>&1
    if %errorlevel% equ 0 (
        echo Purging pip cache...
        pip cache purge
    ) else (
        echo pip not found, skipping.
    )

    where npm >nul 2>&1
    if %errorlevel% equ 0 (
        echo Cleaning npm cache...
        call npm cache clean --force
    ) else (
        echo npm not found, skipping.
    )

    where pnpm >nul 2>&1
    if %errorlevel% equ 0 (
        echo Pruning pnpm store...
        call pnpm store prune
    ) else (
        echo pnpm not found, skipping.
    )
)

:: 13. Browser Caches (Chrome, Edge, Brave, Firefox)
echo.
echo [RISK: LOW-MEDIUM] Clears cached web files only (keeps passwords, bookmarks, history). Close browsers first for best results.
choice /C YN /N /M "Clear Browser Caches (Chrome, Edge, Brave, Firefox)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Browser Caches.
) else (
    call :clear_dir "%LocalAppData%\Google\Chrome\User Data\Default\Cache"
    call :clear_dir "%LocalAppData%\Google\Chrome\User Data\Default\Code Cache"
    call :clear_dir "%LocalAppData%\Microsoft\Edge\User Data\Default\Cache"
    call :clear_dir "%LocalAppData%\Microsoft\Edge\User Data\Default\Code Cache"
    call :clear_dir "%LocalAppData%\BraveSoftware\Brave-Browser\User Data\Default\Cache"
    call :clear_dir "%LocalAppData%\BraveSoftware\Brave-Browser\User Data\Default\Code Cache"
    if exist "%LocalAppData%\Mozilla\Firefox\Profiles" (
        for /d %%P in ("%LocalAppData%\Mozilla\Firefox\Profiles\*") do (
            call :clear_dir "%%P\cache2"
        )
    )
)

echo.
echo ============================================================
echo   Cleanup complete! Files currently in use were skipped.
echo ============================================================
pause
endlocal
exit /b

:clear_dir
set "TARGET_DIR=%~1"
if exist "%TARGET_DIR%" (
    echo Clearing: "%TARGET_DIR%"
    del /f /s /q "%TARGET_DIR%\*" >nul 2>&1
    for /d %%D in ("%TARGET_DIR%\*") do rd /s /q "%%D" >nul 2>&1
) else (
    echo Not found: "%TARGET_DIR%"
)
exit /b
