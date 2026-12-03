# Changelog

All notable changes to `clean_cache.bat`, `clean_cache_dry_run.bat`, and `clean_cache_gui.bat` are documented in this file.

## [1.3.2] - 2026-12-01

### Added
- **60 FPS Slow-Motion Matrix Background (`clean_cache_gui.bat`)**: Added GPU-cached (`BitmapCache` + `TranslateTransform`) slow-motion Matrix rain behind the liquid-glass cards when hardware-accelerated WPF rendering (`RenderCapability.Tier >= 1`) is available, falling back automatically to the static liquid-glass background otherwise.
- **Removed Files & Folders Log (`clean_cache_gui.bat`)**: Tracks all deleted files and folders during live cleanup and prints a `Removed Files & Folders Log` section at the end of the run in both the GUI log pane and the persistent `.log` file.

### Changed
- **Header Tagline & Green Liquid Glass UI (`clean_cache_gui.bat`)**: Replaced the `Administrator Mode` subtitle with `Fully Offline • Fast • Under 100 KB • No Bloat`, and styled the WPF interface to match the project thumbnail with a deep obsidian-emerald backdrop, ambient green glow layers, translucent specular-rimmed glass cards, pill-shaped task toggles with circular green checkmark badges, a `>_` glass header icon, glowing emerald `Total estimated` pill and `Clean Selected` action button, and a dark emerald DWM title bar on Windows 10/11.

### Fixed
- **Non-Interactive .NET Deletion (`clean_cache_gui.bat`)**: Replaced `Remove-Item` calls in `Clear-SafeDirectory` with `[IO.File]::Delete` and `[IO.Directory]::Delete($path, $false)` (clearing `ReadOnly` attributes first) so folders with remaining locked or skipped items never hang on hidden PowerShell confirmation prompts.
- **Recent Items Safety (`clean_cache_gui.bat`, `clean_cache.bat`, `clean_cache_dry_run.bat`)**: Restricted Recent Items cleanup and dashboard size estimation to top-level `*.lnk` shortcuts in `%APPDATA%\Microsoft\Windows\Recent` (`Clear-RecentShortcuts`, `:clear_recent`, `:preview_recent`) so `AutomaticDestinations` and `CustomDestinations` (pinned Quick Access and Jump Lists) are preserved.
- **Hidden Console Startup Pause (`clean_cache_gui.bat`)**: Removed the post-elevation `echo` and `pause` that ran inside the hidden console on PowerShell startup failure (while keeping the initial visible elevation failure message and `pause`).
- **Empty Recycle Bin Handling (`clean_cache_gui.bat`, `clean_cache.bat`, `clean_cache_dry_run.bat`)**: Checks Recycle Bin item count via `Shell.Application` (`NameSpace(10)`) and suppresses progress output (`$ProgressPreference = 'SilentlyContinue'`) so an already-empty Recycle Bin is skipped cleanly instead of reporting an error.
- **Developer Tool Failure Aggregation (`clean_cache_gui.bat`, `clean_cache.bat`)**: Runs all installed developer tool cleaners (`pip`, `npm`, `pnpm`) even when one fails, and reports all failures together at the end of the step.

## [1.3.1] - 2026-12-01

### Fixed
- **Task Execution `try/catch/finally` (`clean_cache_gui.bat`)**: Added per-task and outer `try/catch/finally` in `Run-Tasks` so terminating errors are logged without locking buttons disabled; added a **Cancel** button (`BtnCancel`).
- **Startup & Marker Validation**: Added marker verification (`###POWERSHELL_START###`) and a top-level startup error handler (`Show-StartupError`) with MessageBox + fallback `startup_error.log`, plus UAC elevation error feedback.
- **Persistent Logging Error Handling**: Added `try/catch` around log directory creation and `Add-Content` in `Write-GuiLog`, displaying a warning in the GUI when disk logging is unavailable while preserving the in-app log.
- **Directory Verification & Path Validation (`Clear-SafeDirectory`, `Test-ValidCleanupPath`)**: Added path safety checks (rejecting drive roots/system profile roots), switched post-cleanup directory checks to `-ErrorAction Stop` to distinguish access errors from empty folders, and recorded deleted file counts and bytes recovered.
- **Exception & Application Verification**: Preserved full exception messages for Delivery Optimization, Recycle Bin, Microsoft Store reset, and Disk Cleanup; used `Get-Command -CommandType Application` with a 60-second timeout for `pip`, `npm`, and `pnpm`.

## [1.3.0] - 2026-11-30

### Added
- **PowerShell WPF GUI (`clean_cache_gui.bat`)**: Self-contained single-file `.bat` launcher with a dark-mode WPF desktop UI, hidden console window, live system dashboard, risk-labeled checkboxes, **Select Safe (Low Risk)** / **Clear Selection**, **Dry Run (Preview)** and **Clean Selected** buttons, progress bar, and session logging.

### Removed
- **DISM Component Store Cleanup**: Removed the slow `dism /Online /Cleanup-Image /StartComponentCleanup` option from `clean_cache.bat`, `clean_cache_dry_run.bat`, and `clean_cache_gui.bat`.
- **Store Reset & Disk Cleanup from Default GUI Selection**: Excluded `wsreset.exe` and `cleanmgr` from `clean_cache_gui.bat`'s **Select Safe (Low Risk)** preset so default runs stay fast and do not launch extra windows.

## [1.2.1] - 2026-11-30

### Removed
- **Windows Update Download Cache Cleanup**: Removed the `Clear Windows Update Download Cache?` prompt, `SoftwareDistribution\Download` deletion, and Windows Update service stop/start routines from both `clean_cache.bat` and `clean_cache_dry_run.bat`.

### Changed
- **Console Host Elevation & Font Size Save/Restore**: UAC elevation now launches via `conhost.exe` (`-WindowStyle Maximized`) so font changes apply reliably on Windows 11. `:set_console_ui` saves the original console font (`GetCurrentConsoleFontEx`), enlarges it to bold size `24` (`Cascadia Mono` / `Consolas`), and `:restore_console_ui` reverts it back to normal on completion.

## [1.2.0] - 2026-11-30

### Added
- **Dedicated Dry-Run Script (`clean_cache_dry_run.bat`)**: Separated dry-run previews into a standalone read-only script featuring the Windows Maintenance Dashboard, `[Y/N]` risk-labeled previews, reparse-point checks, multi-profile/active-process browser inspection, Windows Update service state reporting, maximized bold size-16 console UI, and `logs\clean_cache_dry_run_<timestamp>.log` audit logging.

### Removed
- **Dry-Run Mode from `clean_cache.bat`**: Removed `--dry-run`, `/dry-run`, `-n` CLI flags, the interactive dry-run startup prompt, and all conditional `DRY_RUN` branches so `clean_cache.bat` runs directly in live cleanup mode.

## [1.1.0] - 2026-11-30

### Added
- **Windows Maintenance Dashboard (`:show_dashboard`)**: Displays live Windows edition, free disk space on `%SystemDrive%`, processor, RAM, and a live cleanup size estimate (temporary & system files, browser caches, shader cache, update downloads, and total potential cleanup) before cleanup begins, plus remaining free disk space on completion.
- **Dry-Run Mode**: Supports `--dry-run`, `/dry-run`, and `-n` CLI flags as well as an interactive `[Y/N]` prompt at startup to preview targets without deleting files or changing services.
- **Audit Logging (`:log`)**: Saves timestamped session logs to `logs\clean_cache_<timestamp>.log` alongside the script (falling back to `%LocalAppData%\WindowsCacheCleaner\logs`).
- **Microsoft Store Cache Reset**: Added a `[Y/N]` prompt (`RISK: LOW`) to reset the Microsoft Store cache using `wsreset.exe`.
- **Console Readability & Window Size (`:set_console_ui`)**: Opens elevated sessions maximized (`-WindowStyle Maximized` and `ShowWindow` `SW_MAXIMIZE`) and applies bold (`700`) size-16 `Cascadia Mono` (falling back to `Consolas`) on Windows Console Host.

### Fixed
- **Developer Tool Detection (`:clean_dev_tool`)**: Fixed stale parse-time `%errorlevel%` expansion inside parenthesized `if` blocks by isolating `where` checks into a subroutine with runtime `if errorlevel 1` handling and command failure reporting for `pip`, `npm`, and `pnpm`.
- **Admin Elevation Quoting**: Passed the batch file path via `$env:BAT_PATH` instead of embedding `'%~f0'` directly in PowerShell code (preventing apostrophe/path errors) and forwarded arguments via `$env:BAT_ARGS`.
- **Windows Update Service State Preservation (`:clean_windows_update`)**: Checks whether `wuauserv` and `bits` are `RUNNING` before stopping, waits for `STOPPED` confirmation (`:wait_service_stopped`) prior to clearing `SoftwareDistribution\Download`, and restarts only services that were originally running.
- **Multi-Profile & Active Browser Handling (`:clean_chromium_browser`, `:clean_firefox_browser`)**: Enumerates all Chromium user profiles containing `Preferences` (excluding non-profile directories like `ShaderCache`) and all Firefox profile `cache2` folders, while skipping browsers whose processes (`chrome`, `msedge`, `brave`, `firefox`) are currently running.
- **Reparse Point Safety & Result Verification (`:clear_dir`, `:clear_dir_recursive`)**: Skips target directories that are junctions/symlinks (`dir /b /a:l`), deletes files per directory without `/s`, recurses only into non-reparse subdirectories (`dir /b /a:d-l`), and verifies post-cleanup directory state (`[OK]` vs `[PARTIAL]`).
- **DISM Exit Code Checking**: Verifies `dism /Online /Cleanup-Image /StartComponentCleanup` exit status and logs errors instead of assuming success.

## [1.0.0] - 2026-11-30

### Added
- Initial Windows cache cleanup script with UAC auto-elevation, automatic clearing of `%TEMP%`, `Recent`, and `Prefetch`, and `[Y/N]` risk-labeled prompts for Recycle Bin, System Temp, Windows Error Reporting & Crash Dumps, DirectX Shader Cache, Windows Update Download Cache, Delivery Optimization Cache, DISM Component Store Cleanup, Windows Disk Cleanup (`cleanmgr`), developer tool caches (`pip`, `npm`, `pnpm`), and default-profile browser caches.
