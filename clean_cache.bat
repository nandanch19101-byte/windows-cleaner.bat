@echo off
setlocal EnableExtensions

:: Check for Administrator privileges (safe quoting via env var + arg forwarding)
net session >nul 2>&1
if errorlevel 1 (
    echo Requesting administrator privileges...
    set "BAT_PATH=%~f0"
    set "BAT_ARGS=%*"
    powershell -NoProfile -Command "try { if ([string]::IsNullOrWhiteSpace($env:BAT_ARGS)) { Start-Process -FilePath $env:BAT_PATH -Verb RunAs -WindowStyle Maximized } else { Start-Process -FilePath $env:BAT_PATH -ArgumentList $env:BAT_ARGS -Verb RunAs -WindowStyle Maximized } } catch { exit 1 }"
    exit /b
)

:: Configure terminal window (maximize + font size 16 bold sans-mono)
call :set_console_ui

:: Initialize logging
for /f "delims=" %%T in ('powershell -NoProfile -Command "Get-Date -Format 'yyyyMMdd_HHmmss'"') do set "LOG_TS=%%T"
set "LOG_DIR=%~dp0logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
if not exist "%LOG_DIR%" set "LOG_DIR=%LocalAppData%\WindowsCacheCleaner\logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" >nul 2>&1
set "LOG_FILE=%LOG_DIR%\clean_cache_%LOG_TS%.log"

call :log "=== Windows Maintenance Dashboard Session Started ==="

:: Display System Information & Live Cleanup Dashboard
call :show_dashboard

echo.
echo [MODE: LIVE] Administrator cleanup active.
call :log "[MODE] LIVE cleanup active."
echo Log file: "%LOG_FILE%"
echo.

:: 1. Clear %TEMP% folder (automatic)
call :clear_dir "%TEMP%"

:: 2. Clear Recent folder (automatic)
call :clear_dir "%APPDATA%\Microsoft\Windows\Recent"

:: 3. Clear Prefetch folder (automatic)
call :clear_dir "%SystemRoot%\Prefetch"

:: 4. Recycle Bin
echo.
echo [RISK: MEDIUM] Permanently deletes all files currently in the Recycle Bin (irreversible).
choice /C YN /N /M "Empty the Recycle Bin? [Y/N]: "
if errorlevel 2 (
    echo Skipping Recycle Bin.
    call :log "[SKIP] Recycle Bin."
) else (
    echo Emptying Recycle Bin...
    powershell -NoProfile -Command "try { Clear-RecycleBin -Force -ErrorAction Stop } catch { exit 1 }"
    if errorlevel 1 (
        echo [WARN] Could not completely empty Recycle Bin.
        call :log "[WARN] Recycle Bin cleanup reported errors."
    ) else (
        echo [OK] Recycle Bin emptied.
        call :log "[OK] Recycle Bin emptied."
    )
)

:: 5. System Temp
echo.
echo [RISK: LOW] Safe. Clears Windows service/installer temp files; skips files in use.
choice /C YN /N /M "Clear System Temp (%SystemRoot%\Temp)? [Y/N]: "
if errorlevel 2 (
    echo Skipping System Temp.
    call :log "[SKIP] System Temp."
) else (
    call :clear_dir "%SystemRoot%\Temp"
)

:: 6. Windows Error Reporting & Crash Dumps
echo.
echo [RISK: LOW] Safe. Only removes crash logs and memory dumps used for debugging.
choice /C YN /N /M "Clear Windows Error Reporting and Crash Dumps? [Y/N]: "
if errorlevel 2 (
    echo Skipping Error Reporting and Crash Dumps.
    call :log "[SKIP] Error Reporting and Crash Dumps."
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
    call :log "[SKIP] DirectX Shader Cache."
) else (
    call :clear_dir "%LocalAppData%\D3DSCache"
)

:: 8. Windows Update Download Cache (preserves original service state)
echo.
echo [RISK: LOW-MEDIUM] Temporarily stops running Windows Update services; pending updates will re-download.
choice /C YN /N /M "Clear Windows Update Download Cache? [Y/N]: "
if errorlevel 2 (
    echo Skipping Windows Update Download Cache.
    call :log "[SKIP] Windows Update Download Cache."
) else (
    call :clean_windows_update
)

:: 9. Delivery Optimization Cache
echo.
echo [RISK: LOW] Safe. Clears cached P2P Windows Update and Store download files.
choice /C YN /N /M "Clear Delivery Optimization Cache? [Y/N]: "
if errorlevel 2 (
    echo Skipping Delivery Optimization Cache.
    call :log "[SKIP] Delivery Optimization Cache."
) else (
    echo Clearing Delivery Optimization Cache...
    powershell -NoProfile -Command "try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop } catch { exit 1 }"
    if errorlevel 1 (
        echo [WARN] Delivery Optimization Cache cleanup failed or not supported.
        call :log "[WARN] Delivery Optimization Cache cleanup failed."
    ) else (
        echo [OK] Delivery Optimization Cache cleared.
        call :log "[OK] Delivery Optimization Cache cleared."
    )
)

:: 10. Microsoft Store Cache (wsreset.exe)
echo.
echo [RISK: LOW] Safe. Resets Microsoft Store cache using wsreset.exe (Store may open briefly).
choice /C YN /N /M "Reset Microsoft Store cache (wsreset.exe)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Microsoft Store cache reset.
    call :log "[SKIP] Microsoft Store cache reset."
) else (
    where wsreset.exe >nul 2>&1
    if errorlevel 1 (
        echo [WARN] wsreset.exe not found on this system.
        call :log "[WARN] wsreset.exe not found."
    ) else (
        echo Resetting Microsoft Store cache...
        start "" wsreset.exe
        echo [OK] Launched wsreset.exe.
        call :log "[OK] Launched wsreset.exe."
    )
)

:: 11. DISM Component Store Cleanup
echo.
echo [RISK: LOW-MEDIUM] Removes superseded update backups (cannot uninstall prior updates). Takes 1-3 mins.
choice /C YN /N /M "Run DISM Component Store Cleanup? [Y/N]: "
if errorlevel 2 (
    echo Skipping DISM Component Store Cleanup.
    call :log "[SKIP] DISM Component Store Cleanup."
) else (
    echo Running DISM cleanup...
    dism /Online /Cleanup-Image /StartComponentCleanup
    if errorlevel 1 (
        echo [WARN] DISM cleanup failed or exited with an error.
        call :log "[WARN] DISM cleanup failed."
    ) else (
        echo [OK] DISM Component Store Cleanup completed successfully.
        call :log "[OK] DISM Component Store Cleanup succeeded."
    )
)

:: 12. Windows Disk Cleanup
echo.
echo [RISK: LOW] Safe. Opens Windows Disk Cleanup utility for additional system cleanup.
choice /C YN /N /M "Launch Windows Disk Cleanup (cleanmgr)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Windows Disk Cleanup.
    call :log "[SKIP] Windows Disk Cleanup."
) else (
    echo Launching Disk Cleanup...
    start "" cleanmgr
    call :log "[OK] Launched cleanmgr."
)

:: 13. Developer Tool Caches (pip, npm, pnpm)
echo.
echo [RISK: LOW] Safe. Clears local package download caches (skips tools not installed).
choice /C YN /N /M "Clear Developer Tool Caches (pip, npm, pnpm)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Developer Tool Caches.
    call :log "[SKIP] Developer Tool Caches."
) else (
    call :clean_dev_tool "pip" "pip cache purge"
    call :clean_dev_tool "npm" "npm cache clean --force"
    call :clean_dev_tool "pnpm" "pnpm store prune"
)

:: 14. Browser Caches (All profiles for Chrome, Edge, Brave, Firefox; skips running browsers)
echo.
echo [RISK: LOW-MEDIUM] Clears cached web files across ALL profiles (keeps passwords, bookmarks, history). Running browsers are skipped.
choice /C YN /N /M "Clear Browser Caches (Chrome, Edge, Brave, Firefox)? [Y/N]: "
if errorlevel 2 (
    echo Skipping Browser Caches.
    call :log "[SKIP] Browser Caches."
) else (
    call :clean_chromium_browser "Google Chrome" "%LocalAppData%\Google\Chrome\User Data" "chrome"
    call :clean_chromium_browser "Microsoft Edge" "%LocalAppData%\Microsoft\Edge\User Data" "msedge"
    call :clean_chromium_browser "Brave" "%LocalAppData%\BraveSoftware\Brave-Browser\User Data" "brave"
    call :clean_firefox_browser
)

echo.
echo ============================================================
for /f "delims=" %%F in ('powershell -NoProfile -Command "$d = Get-PSDrive ($env:SystemDrive[0]); '{0:N1} GB' -f ($d.Free / 1GB)"') do set "FREE_AFTER=%%F"
echo   Cleanup complete! Free space on %SystemDrive%: %FREE_AFTER%
call :log "=== Cleanup Complete | Free space on %SystemDrive%: %FREE_AFTER% ==="
echo   Log saved to: "%LOG_FILE%"
echo ============================================================
pause
endlocal
exit /b

:: ============================================================
:: Subroutines
:: ============================================================

:clean_dev_tool
set "TOOL_NAME=%~1"
set "TOOL_CMD=%~2"
where %TOOL_NAME% >nul 2>&1
if errorlevel 1 (
    echo %TOOL_NAME% not found, skipping.
    call :log "[SKIP] %TOOL_NAME% not installed."
    exit /b 0
)
echo Cleaning %TOOL_NAME% cache...
call :log "Running: %TOOL_CMD%"
call %TOOL_CMD%
if errorlevel 1 (
    echo [WARN] %TOOL_NAME% cache cleanup failed.
    call :log "[WARN] %TOOL_NAME% cache cleanup returned an error."
) else (
    echo [OK] %TOOL_NAME% cache cleaned.
    call :log "[OK] %TOOL_NAME% cache cleaned."
)
exit /b 0

:clean_windows_update
set "WU_WAS_RUNNING=0"
set "BITS_WAS_RUNNING=0"

sc query wuauserv 2>nul | findstr /I "STATE" | findstr /I "RUNNING" >nul 2>&1
if not errorlevel 1 set "WU_WAS_RUNNING=1"

sc query bits 2>nul | findstr /I "STATE" | findstr /I "RUNNING" >nul 2>&1
if not errorlevel 1 set "BITS_WAS_RUNNING=1"

if "%WU_WAS_RUNNING%"=="1" (
    echo Stopping wuauserv...
    net stop wuauserv >nul 2>&1
    call :wait_service_stopped wuauserv
    if errorlevel 1 (
        echo [WARN] Failed to stop wuauserv. Skipping SoftwareDistribution\Download cleanup.
        call :log "[WARN] Failed to stop wuauserv; aborted Windows Update cache cleanup."
        exit /b 1
    )
)

if "%BITS_WAS_RUNNING%"=="1" (
    echo Stopping bits...
    net stop bits >nul 2>&1
    call :wait_service_stopped bits
    if errorlevel 1 (
        echo [WARN] Failed to stop bits. Restoring wuauserv if needed and skipping cleanup.
        call :log "[WARN] Failed to stop bits; aborted Windows Update cache cleanup."
        if "%WU_WAS_RUNNING%"=="1" net start wuauserv >nul 2>&1
        exit /b 1
    )
)

call :clear_dir "%SystemRoot%\SoftwareDistribution\Download"

if "%BITS_WAS_RUNNING%"=="1" (
    echo Restoring bits service...
    net start bits >nul 2>&1
)
if "%WU_WAS_RUNNING%"=="1" (
    echo Restoring wuauserv service...
    net start wuauserv >nul 2>&1
)
call :log "[OK] Windows Update cleanup finished (restored original service states)."
exit /b 0

:wait_service_stopped
set "SVC_NAME=%~1"
for /L %%I in (1,1,10) do (
    sc query "%SVC_NAME%" 2>nul | findstr /I "STATE" | findstr /I "STOPPED" >nul 2>&1
    if not errorlevel 1 exit /b 0
    timeout /t 1 /nobreak >nul 2>&1
)
exit /b 1

:clean_chromium_browser
set "B_NAME=%~1"
set "B_DATA=%~2"
set "B_PROC=%~3"
if not exist "%B_DATA%" (
    echo %B_NAME% user data not found, skipping.
    exit /b 0
)
powershell -NoProfile -Command "if (Get-Process -Name '%B_PROC%' -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }" >nul 2>&1
if not errorlevel 1 (
    echo [SKIP] %B_NAME% is currently running ^(%B_PROC%.exe^). Close it first to clean all caches.
    call :log "[SKIP] %B_NAME% running (%B_PROC%.exe)."
    exit /b 0
)
for /d %%P in ("%B_DATA%\*") do (
    if exist "%%P\Preferences" (
        call :clear_dir "%%P\Cache"
        call :clear_dir "%%P\Code Cache"
    )
)
exit /b 0

:clean_firefox_browser
set "FF_DIR=%LocalAppData%\Mozilla\Firefox\Profiles"
if not exist "%FF_DIR%" (
    echo Mozilla Firefox profiles not found, skipping.
    exit /b 0
)
powershell -NoProfile -Command "if (Get-Process -Name 'firefox' -ErrorAction SilentlyContinue) { exit 0 } else { exit 1 }" >nul 2>&1
if not errorlevel 1 (
    echo [SKIP] Mozilla Firefox is currently running ^(firefox.exe^). Close it first to clean all caches.
    call :log "[SKIP] Mozilla Firefox running (firefox.exe)."
    exit /b 0
)
for /d %%P in ("%FF_DIR%\*") do (
    call :clear_dir "%%P\cache2"
)
exit /b 0

:clear_dir
set "TARGET_DIR=%~1"
if "%TARGET_DIR%"=="" exit /b 0
if "%TARGET_DIR:~-1%"=="\" set "TARGET_DIR=%TARGET_DIR:~0,-1%"
if "%TARGET_DIR:~-1%"==":" exit /b 1

if not exist "%TARGET_DIR%" (
    echo Not found: "%TARGET_DIR%"
    call :log "[NOT FOUND] %TARGET_DIR%"
    exit /b 0
)

:: Check if TARGET_DIR itself is a reparse point (junction/symlink)
for %%I in ("%TARGET_DIR%") do (
    set "TARGET_LEAF=%%~nxI"
    set "TARGET_PARENT=%%~dpI"
)
dir /b /a:l "%TARGET_PARENT%" 2>nul | findstr /X /I /C:"%TARGET_LEAF%" >nul 2>&1
if not errorlevel 1 (
    echo [SKIP] Reparse point detected, skipping: "%TARGET_DIR%"
    call :log "[SKIP] Reparse point: %TARGET_DIR%"
    exit /b 0
)

echo Clearing: "%TARGET_DIR%"
call :clear_dir_recursive "%TARGET_DIR%"

dir /b /a "%TARGET_DIR%" 2>nul | findstr . >nul 2>&1
if errorlevel 1 (
    echo [OK] Cleared: "%TARGET_DIR%"
    call :log "[OK] Cleared: %TARGET_DIR%"
) else (
    echo [PARTIAL] Cleared "%TARGET_DIR%" ^(some items in use or protected^)
    call :log "[PARTIAL] %TARGET_DIR% (some items locked/remaining)"
)
exit /b 0

:clear_dir_recursive
:: Delete files in current folder only (no /s, so junctions are never traversed)
del /f /q "%~1\*" >nul 2>&1
del /f /q /a:h "%~1\*" >nul 2>&1
:: Recurse only into non-reparse subdirectories (/a:d-l excludes junctions/symlinks)
for /f "delims=" %%D in ('dir /b /a:d-l "%~1" 2^>nul') do (
    call :clear_dir_recursive "%~1\%%D"
    rd /q "%~1\%%D" >nul 2>&1
)
exit /b 0

:log
if defined LOG_FILE (
    >>"%LOG_FILE%" echo [%date% %time%] %~1
)
exit /b 0

:show_dashboard
cls
powershell -NoProfile -Command "$os = 'Windows'; try { $c = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).Caption; if ($c) { $os = $c -replace 'Microsoft\s+', '' } } catch { $os = [System.Environment]::OSVersion.VersionString }; $drv = $null; try { $drv = Get-PSDrive ($env:SystemDrive.Substring(0,1)) -ErrorAction Stop } catch {}; $freeDisk = if ($drv) { '{0:N1} GB' -f ($drv.Free / 1GB) } else { 'N/A' }; $cpu = $env:PROCESSOR_IDENTIFIER; try { $p = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name; if ($p) { $cpu = $p } } catch {}; $ram = 'N/A'; try { $rb = (Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory; if ($rb) { $ram = '{0:N0} GB' -f ($rb / 1GB) } } catch {}; function Get-FolderSize([string[]]$paths) { [int64]$sum = 0; foreach ($p in $paths) { if ($p -and (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) { $item = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue; if ($item -and -not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { $m = Get-ChildItem -LiteralPath $p -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } | Measure-Object -Property Length -Sum; if ($m.Sum) { $sum += [int64]$m.Sum } } } }; return $sum }; function Fmt([int64]$b) { if ($b -ge 1GB) { return ('{0:N2} GB' -f ($b / 1GB)) } elseif ($b -ge 1MB) { return ('{0:N0} MB' -f ($b / 1MB)) } elseif ($b -gt 0) { return ('{0:N0} KB' -f ($b / 1KB)) } else { return '0 MB' } }; $tempSize = Get-FolderSize @($env:TEMP, (Join-Path $env:SystemRoot 'Temp'), (Join-Path $env:APPDATA 'Microsoft\Windows\Recent'), (Join-Path $env:SystemRoot 'Prefetch'), (Join-Path $env:ProgramData 'Microsoft\Windows\WER'), (Join-Path $env:LocalAppData 'CrashDumps')); $browserPaths = @(); foreach ($ud in @((Join-Path $env:LocalAppData 'Google\Chrome\User Data'), (Join-Path $env:LocalAppData 'Microsoft\Edge\User Data'), (Join-Path $env:LocalAppData 'BraveSoftware\Brave-Browser\User Data'))) { if (Test-Path -LiteralPath $ud -ErrorAction SilentlyContinue) { Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Preferences') -ErrorAction SilentlyContinue } | ForEach-Object { $browserPaths += (Join-Path $_.FullName 'Cache'); $browserPaths += (Join-Path $_.FullName 'Code Cache') } } }; $ff = Join-Path $env:LocalAppData 'Mozilla\Firefox\Profiles'; if (Test-Path -LiteralPath $ff -ErrorAction SilentlyContinue) { Get-ChildItem -LiteralPath $ff -Directory -ErrorAction SilentlyContinue | ForEach-Object { $browserPaths += (Join-Path $_.FullName 'cache2') } }; $browserSize = Get-FolderSize $browserPaths; $shaderSize = Get-FolderSize @((Join-Path $env:LocalAppData 'D3DSCache')); $wuSize = Get-FolderSize @((Join-Path $env:SystemRoot 'SoftwareDistribution\Download')); $totalSize = $tempSize + $browserSize + $shaderSize + $wuSize; Write-Host '============================================================'; Write-Host '  Windows Maintenance Dashboard'; Write-Host '============================================================'; Write-Host ('  Windows   : {0}' -f $os.Trim()); Write-Host ('  Disk space: {0} free ({1})' -f $freeDisk, $env:SystemDrive); Write-Host ('  Processor : {0}' -f $cpu.Trim()); Write-Host ('  RAM       : {0}' -f $ram); Write-Host ''; Write-Host '  Cleanup summary (Live Scan):'; Write-Host ('  {0,-28} {1,12}' -f 'Category', 'Estimated'); Write-Host ('  {0,-28} {1,12}' -f '----------------------------', '------------'); Write-Host ('  {0,-28} {1,12}' -f 'Temporary & system files', (Fmt $tempSize)); Write-Host ('  {0,-28} {1,12}' -f 'Browser caches', (Fmt $browserSize)); Write-Host ('  {0,-28} {1,12}' -f 'Shader cache', (Fmt $shaderSize)); Write-Host ('  {0,-28} {1,12}' -f 'Update downloads', (Fmt $wuSize)); Write-Host ('  {0,-28} {1,12}' -f '----------------------------', '------------'); Write-Host ('  {0,-28} {1,12}' -f 'Total potential cleanup', (Fmt $totalSize)); Write-Host '============================================================'"
exit /b 0

:set_console_ui
powershell -NoProfile -Command "Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public class ConsoleUI { [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] public struct CONSOLE_FONT_INFOEX { public uint cbSize; public uint nFont; public short dwFontSizeX; public short dwFontSizeY; public int FontFamily; public int FontWeight; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string FaceName; } [DllImport(\"kernel32.dll\", SetLastError = true)] static extern IntPtr GetStdHandle(int nStdHandle); [DllImport(\"kernel32.dll\")] static extern IntPtr GetConsoleWindow(); [DllImport(\"kernel32.dll\", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool SetCurrentConsoleFontEx(IntPtr h, bool max, ref CONSOLE_FONT_INFOEX info); [DllImport(\"user32.dll\")] static extern bool ShowWindow(IntPtr hWnd, int nCmdShow); public static void Apply() { IntPtr w = GetConsoleWindow(); if (w != IntPtr.Zero) ShowWindow(w, 3); IntPtr h = GetStdHandle(-11); var i = new CONSOLE_FONT_INFOEX(); i.cbSize = (uint)Marshal.SizeOf(typeof(CONSOLE_FONT_INFOEX)); i.dwFontSizeY = 16; i.FontFamily = 54; i.FontWeight = 700; i.FaceName = \"Cascadia Mono\"; if (!SetCurrentConsoleFontEx(h, false, ref i)) { i.FaceName = \"Consolas\"; SetCurrentConsoleFontEx(h, false, ref i); } } }'; [ConsoleUI]::Apply()" >nul 2>&1
exit /b 0
