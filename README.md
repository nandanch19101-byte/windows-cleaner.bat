# Windows Cache & Space Cleaner

![Windows Cache Cleaner](thumbnail.jpg)

A lightweight, open-source Windows 10 & 11 cache cleaner written in pure Batch and PowerShell WPF. No installer, no background services, no ads, and no registry edits.

## Included Tools

- **`clean_cache_gui.bat`** *(~22 KB)* — Dark-mode desktop GUI with checkboxes, risk labels, **Select Safe (Low Risk)** / **Clear Selection**, a live progress bar, and **Dry Run (Preview)** + **Clean Selected** buttons.
- **`clean_cache.bat`** *(~18 KB)* — Interactive terminal cleaner that opens maximized in `conhost.exe` with a bold size-20 font (and restores your original console font on exit).
- **`clean_cache_dry_run.bat`** *(~16 KB)* — Dedicated read-only terminal preview script that reports what would be cleaned without modifying anything.

## Features

- **Live Maintenance Dashboard**: Displays Windows edition, free disk space, CPU, RAM, and live estimated cleanup sizes before you clean (plus updated free space afterward).
- **Safe & Automatic Cleanup**: User Temp (`%TEMP%`), Recent Items, and Windows Prefetch.
- **Optional Risk-Labeled Cleanup**:
  - `[LOW]` System Temp (`Windows\Temp`), Windows Error Reporting & Crash Dumps, DirectX Shader Cache (`D3DSCache`)
  - `[LOW]` Delivery Optimization Cache, Microsoft Store Cache (`wsreset.exe`), Windows Disk Cleanup (`cleanmgr`), Developer Caches (`pip`, `npm`, `pnpm` — skips tools not installed)
  - `[LOW-MEDIUM]` Multi-Profile Browser Caches (Chrome, Edge, Brave, Firefox — clears cached web files only while keeping bookmarks, passwords, and history; skips any browser currently running)
  - `[MEDIUM]` Empty Recycle Bin (with explicit confirmation)
- **Built-in Safety & Logging**:
  - UAC auto-elevation supporting paths with spaces and apostrophes
  - Skips directory junctions/reparse points and locked files (`[OK]` vs `[PARTIAL]`)
  - Saves timestamped audit logs to `logs\`

## Usage

1. Double-click **`clean_cache_gui.bat`** (for the desktop GUI) or **`clean_cache.bat`** (for the terminal version), or run **`clean_cache_dry_run.bat`** first to preview safely.
2. Accept the Administrator UAC prompt.
3. Choose the items you want to clean and review the log in `logs\` when finished.

## Requirements

- Windows 10 or Windows 11 (uses built-in PowerShell 5.1+ and .NET WPF)
