@echo off
net session >nul 2>&1
if errorlevel 1 (
    set "BAT_PATH=%~f0"
    powershell -NoProfile -WindowStyle Hidden -Command "try { Start-Process -FilePath $env:BAT_PATH -Verb RunAs -WindowStyle Hidden -ErrorAction Stop } catch { exit 1 }"
    if errorlevel 1 (
        echo Administrator elevation failed or was cancelled.
        pause
        exit /b 1
    )
    exit /b 0
)
set "SCRIPT_PATH=%~f0"
powershell -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -Command "try { $c = [IO.File]::ReadAllText($env:SCRIPT_PATH); $m = '###POWERSHELL_' + 'START###'; $i = $c.LastIndexOf($m); if ($i -lt 0) { throw 'Embedded PowerShell section not found.' }; Invoke-Expression $c.Substring($i + $m.Length) } catch { Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue; [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Startup Error', 'OK', 'Error') | Out-Null; exit 1 }"
if errorlevel 1 (
    echo Failed to start Windows Cache ^& Space Cleaner GUI.
    pause
    exit /b 1
)
exit /b 0

###POWERSHELL_START###
$ErrorActionPreference = 'Stop'

function Show-StartupError([string]$message) {
    try {
        $fallbackDir = Join-Path $env:LocalAppData 'WindowsCacheCleaner\logs'
        New-Item -ItemType Directory -Path $fallbackDir -Force -ErrorAction SilentlyContinue | Out-Null
        $errLog = Join-Path $fallbackDir 'startup_error.log'
        Add-Content -LiteralPath $errLog -Value ("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $message) -ErrorAction SilentlyContinue
    } catch {}
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
        [System.Windows.Forms.MessageBox]::Show($message, 'Windows Cache & Space Cleaner - Startup Error', 'OK', 'Error') | Out-Null
    } catch {
        Write-Error $message
    }
}

try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Cache &amp; Space Cleaner"
        Width="880" Height="760" MinWidth="760" MinHeight="640"
        WindowStartupLocation="CenterScreen"
        Background="#0F172A" Foreground="#E2E8F0"
        FontFamily="Segoe UI" FontSize="13">
    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#1E293B"/>
            <Setter Property="Foreground" Value="#F8FAFC"/>
            <Setter Property="BorderBrush" Value="#334155"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="14,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="6" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter Property="Opacity" Value="0.88"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
        <Style TargetType="CheckBox">
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="Margin" Value="0,4"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
        </Style>
    </Window.Resources>

    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="185"/>
            <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <DockPanel Grid.Row="0" Margin="0,0,0,12">
            <StackPanel>
                <TextBlock Text="Windows Cache &amp; Space Cleaner" FontSize="22" FontWeight="Bold" Foreground="#38BDF8"/>
                <TextBlock Text="Administrator Mode  |  Safe, Transparent Cleanup" FontSize="12" Foreground="#94A3B8" Margin="0,2,0,0"/>
            </StackPanel>
            <Button x:Name="BtnRefresh" Content="Refresh Scan" HorizontalAlignment="Right" VerticalAlignment="Center"/>
        </DockPanel>

        <!-- System Dashboard -->
        <Border Grid.Row="1" Background="#1E293B" BorderBrush="#334155" BorderThickness="1" CornerRadius="8" Padding="14" Margin="0,0,0,12">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" Margin="0,0,12,0">
                    <TextBlock Text="SYSTEM INFORMATION" FontSize="11" FontWeight="Bold" Foreground="#38BDF8" Margin="0,0,0,6"/>
                    <TextBlock x:Name="TxtOS" Text="Windows: Scanning..." Margin="0,2"/>
                    <TextBlock x:Name="TxtDisk" Text="Disk Free: Scanning..." Margin="0,2"/>
                    <TextBlock x:Name="TxtCPU" Text="Processor: Scanning..." Margin="0,2" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="TxtRAM" Text="RAM: Scanning..." Margin="0,2"/>
                </StackPanel>
                <StackPanel Grid.Column="1" Margin="12,0,0,0">
                    <TextBlock Text="POTENTIAL CLEANUP (LIVE SCAN)" FontSize="11" FontWeight="Bold" Foreground="#34D399" Margin="0,0,0,6"/>
                    <TextBlock x:Name="TxtTempSize" Text="Temporary &amp; system files: ..." Margin="0,2"/>
                    <TextBlock x:Name="TxtBrowserSize" Text="Browser caches: ..." Margin="0,2"/>
                    <TextBlock x:Name="TxtShaderSize" Text="DirectX shader cache: ..." Margin="0,2"/>
                    <TextBlock x:Name="TxtTotalSize" Text="Total estimated: ..." FontWeight="Bold" Foreground="#34D399" Margin="0,4,0,0"/>
                </StackPanel>
            </Grid>
        </Border>

        <!-- Cleanup Options -->
        <Border Grid.Row="2" Background="#1E293B" BorderBrush="#334155" BorderThickness="1" CornerRadius="8" Padding="14" Margin="0,0,0,12">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                </Grid.RowDefinitions>
                <DockPanel Grid.Row="0" Margin="0,0,0,8">
                    <TextBlock Text="SELECT CLEANUP TASKS" FontSize="11" FontWeight="Bold" Foreground="#38BDF8" VerticalAlignment="Center"/>
                    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                        <Button x:Name="BtnSelectLow" Content="Select Safe (Low Risk)" Padding="10,4" FontSize="11" Margin="0,0,6,0"/>
                        <Button x:Name="BtnSelectNone" Content="Clear Selection" Padding="10,4" FontSize="11"/>
                    </StackPanel>
                </DockPanel>
                <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
                    <StackPanel>
                        <CheckBox x:Name="ChkUserTemp" IsChecked="True" Content="[LOW] User Temp (%TEMP%)"/>
                        <CheckBox x:Name="ChkRecent" IsChecked="True" Content="[LOW] Recent Items List"/>
                        <CheckBox x:Name="ChkPrefetch" IsChecked="True" Content="[LOW] Windows Prefetch"/>
                        <CheckBox x:Name="ChkSysTemp" IsChecked="True" Content="[LOW] System Temp (Windows\Temp)"/>
                        <CheckBox x:Name="ChkWER" IsChecked="True" Content="[LOW] Windows Error Reporting &amp; Crash Dumps"/>
                        <CheckBox x:Name="ChkShader" IsChecked="True" Content="[LOW] DirectX Shader Cache (D3DSCache)"/>
                        <CheckBox x:Name="ChkDelivery" IsChecked="False" Content="[LOW] Delivery Optimization Cache"/>
                        <CheckBox x:Name="ChkStore" IsChecked="False" Content="[LOW] Reset Microsoft Store Cache (wsreset.exe)"/>
                        <CheckBox x:Name="ChkDevTools" IsChecked="False" Content="[LOW] Developer Tool Caches (pip, npm, pnpm)"/>
                        <CheckBox x:Name="ChkCleanmgr" IsChecked="False" Content="[LOW] Launch Windows Disk Cleanup (cleanmgr)"/>
                        <CheckBox x:Name="ChkBrowsers" IsChecked="False" Content="[LOW-MEDIUM] Browser Caches (Chrome, Edge, Brave, Firefox - all profiles, skips running)"/>
                        <CheckBox x:Name="ChkRecycle" IsChecked="False" Foreground="#FBBF24" Content="[MEDIUM] Empty Recycle Bin (permanently deletes files)"/>
                    </StackPanel>
                </ScrollViewer>
            </Grid>
        </Border>

        <!-- Progress Bar -->
        <Grid Grid.Row="3" Margin="0,0,0,8">
            <ProgressBar x:Name="ProgBar" Height="18" Minimum="0" Maximum="100" Value="0" Background="#1E293B" Foreground="#38BDF8" BorderBrush="#334155"/>
            <TextBlock x:Name="TxtStatus" Text="Ready" HorizontalAlignment="Center" VerticalAlignment="Center" FontSize="11" FontWeight="SemiBold" Foreground="#F8FAFC"/>
        </Grid>

        <!-- Output Log -->
        <TextBox x:Name="TxtLog" Grid.Row="4" IsReadOnly="True" TextWrapping="Wrap"
                 VerticalScrollBarVisibility="Auto" Background="#020617" Foreground="#CBD5E1"
                 BorderBrush="#334155" BorderThickness="1" FontFamily="Cascadia Mono, Consolas" FontSize="12" Padding="8" Margin="0,0,0,12"/>

        <!-- Action Buttons -->
        <DockPanel Grid.Row="5">
            <TextBlock x:Name="TxtLogPath" Text="Log: logs\" VerticalAlignment="Center" FontSize="11" Foreground="#64748B" TextTrimming="CharacterEllipsis" MaxWidth="420"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                <Button x:Name="BtnCancel" Content="Cancel" Margin="0,0,10,0" Background="#7F1D1D" BorderBrush="#EF4444" IsEnabled="False"/>
                <Button x:Name="BtnDryRun" Content="Dry Run (Preview)" Margin="0,0,10,0" Background="#334155"/>
                <Button x:Name="BtnClean" Content="Clean Selected" Background="#0284C7" BorderBrush="#38BDF8" FontWeight="Bold"/>
            </StackPanel>
        </DockPanel>
    </Grid>
</Window>
'@

    $reader = [System.Xml.XmlNodeReader]::new([xml]$xaml)
    $win = [Windows.Markup.XamlReader]::Load($reader)
}
catch {
    Show-StartupError ("Failed to initialize GUI: " + $_.Exception.Message)
    exit 1
}

$ui = @{}
foreach ($n in @('BtnRefresh','BtnSelectLow','BtnSelectNone','BtnCancel','BtnDryRun','BtnClean','TxtOS','TxtDisk','TxtCPU','TxtRAM','TxtTempSize','TxtBrowserSize','TxtShaderSize','TxtTotalSize','ProgBar','TxtStatus','TxtLog','TxtLogPath','ChkUserTemp','ChkRecent','ChkPrefetch','ChkSysTemp','ChkWER','ChkShader','ChkDelivery','ChkStore','ChkDevTools','ChkCleanmgr','ChkBrowsers','ChkRecycle')) {
    $ui[$n] = $win.FindName($n)
}

$script:cancelRequested = $false
$script:diskLogAvailable = $true
$script:logWriteWarned = $false
$script:totalDeletedFiles = 0
$script:totalRecoveredBytes = [int64]0

$scriptDir = if ($env:SCRIPT_PATH) { Split-Path -Parent $env:SCRIPT_PATH } else { $PSScriptRoot }
$logDir = Join-Path $scriptDir 'logs'
try {
    New-Item -ItemType Directory -Path $logDir -Force -ErrorAction Stop | Out-Null
}
catch {
    $logDir = Join-Path $env:LocalAppData 'WindowsCacheCleaner\logs'
    try {
        New-Item -ItemType Directory -Path $logDir -Force -ErrorAction Stop | Out-Null
    }
    catch {
        $script:diskLogAvailable = $false
        $ui.TxtLogPath.Foreground = '#FBBF24'
        $ui.TxtLogPath.Text = "Warning: Persistent log unavailable ($($_.Exception.Message))"
    }
}

$logFile = if ($script:diskLogAvailable) {
    Join-Path $logDir ("clean_cache_gui_{0}.log" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))
} else { $null }

if ($script:diskLogAvailable) {
    $ui.TxtLogPath.Text = "Log: $logFile"
}

function Do-UiEvents {
    try {
        [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
    } catch {}
}

function Write-GuiLog([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg
    if ($script:diskLogAvailable -and $logFile) {
        try {
            Add-Content -LiteralPath $logFile -Value $line -ErrorAction Stop
        }
        catch {
            $script:diskLogAvailable = $false
            if (-not $script:logWriteWarned) {
                $script:logWriteWarned = $true
                $errMsg = $_.Exception.Message
                $win.Dispatcher.Invoke([action]{
                    $ui.TxtLogPath.Foreground = '#FBBF24'
                    $ui.TxtLogPath.Text = "Warning: Disk logging failed ($errMsg)"
                    $ui.TxtLog.AppendText("[WARN] Disk logging unavailable: $errMsg`r`n")
                })
            }
        }
    }
    $win.Dispatcher.Invoke([action]{
        $ui.TxtLog.AppendText($line + "`r`n")
        $ui.TxtLog.ScrollToEnd()
    })
}

function Get-SafeFolderSize([string[]]$paths) {
    [int64]$sum = 0
    foreach ($p in $paths) {
        if ($p -and (Test-Path -LiteralPath $p -ErrorAction SilentlyContinue)) {
            $item = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
            if ($item -and -not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                $m = Get-ChildItem -LiteralPath $p -Recurse -File -Force -ErrorAction SilentlyContinue |
                     Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } |
                     Measure-Object -Property Length -Sum
                if ($m.Sum) { $sum += [int64]$m.Sum }
            }
        }
    }
    return $sum
}

function Format-Bytes([int64]$b) {
    if ($b -ge 1GB) { return ('{0:N2} GB' -f ($b / 1GB)) }
    elseif ($b -ge 1MB) { return ('{0:N0} MB' -f ($b / 1MB)) }
    elseif ($b -gt 0) { return ('{0:N0} KB' -f ($b / 1KB)) }
    else { return '0 MB' }
}

function Update-Dashboard {
    $os = 'Windows'
    try { $c = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).Caption; if ($c) { $os = $c -replace 'Microsoft\s+', '' } } catch { $os = [Environment]::OSVersion.VersionString }
    $drv = $null
    try { $drv = Get-PSDrive ($env:SystemDrive.Substring(0,1)) -ErrorAction Stop } catch {}
    $freeDisk = if ($drv) { '{0:N1} GB free ({1})' -f ($drv.Free / 1GB), $env:SystemDrive } else { 'N/A' }
    $cpu = $env:PROCESSOR_IDENTIFIER
    try { $p = (Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1).Name; if ($p) { $cpu = $p } } catch {}
    $ram = 'N/A'
    try { $rb = (Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory; if ($rb) { $ram = '{0:N0} GB' -f ($rb / 1GB) } } catch {}

    $tempPaths = @($env:TEMP, (Join-Path $env:SystemRoot 'Temp'), (Join-Path $env:APPDATA 'Microsoft\Windows\Recent'), (Join-Path $env:SystemRoot 'Prefetch'), (Join-Path $env:ProgramData 'Microsoft\Windows\WER'), (Join-Path $env:LocalAppData 'CrashDumps'))
    $browserPaths = @()
    foreach ($ud in @((Join-Path $env:LocalAppData 'Google\Chrome\User Data'), (Join-Path $env:LocalAppData 'Microsoft\Edge\User Data'), (Join-Path $env:LocalAppData 'BraveSoftware\Brave-Browser\User Data'))) {
        if (Test-Path -LiteralPath $ud -ErrorAction SilentlyContinue) {
            Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Preferences') -ErrorAction SilentlyContinue } | ForEach-Object {
                $browserPaths += (Join-Path $_.FullName 'Cache')
                $browserPaths += (Join-Path $_.FullName 'Code Cache')
            }
        }
    }
    $ff = Join-Path $env:LocalAppData 'Mozilla\Firefox\Profiles'
    if (Test-Path -LiteralPath $ff -ErrorAction SilentlyContinue) {
        Get-ChildItem -LiteralPath $ff -Directory -ErrorAction SilentlyContinue | ForEach-Object { $browserPaths += (Join-Path $_.FullName 'cache2') }
    }

    $tSize = Get-SafeFolderSize $tempPaths
    $bSize = Get-SafeFolderSize $browserPaths
    $sSize = Get-SafeFolderSize @((Join-Path $env:LocalAppData 'D3DSCache'))
    $tot = $tSize + $bSize + $sSize

    $ui.TxtOS.Text = "Windows: $($os.Trim())"
    $ui.TxtDisk.Text = "Disk Free: $freeDisk"
    $ui.TxtCPU.Text = "Processor: $($cpu.Trim())"
    $ui.TxtRAM.Text = "RAM: $ram"
    $ui.TxtTempSize.Text = "Temporary & system files: $(Format-Bytes $tSize)"
    $ui.TxtBrowserSize.Text = "Browser caches: $(Format-Bytes $bSize)"
    $ui.TxtShaderSize.Text = "DirectX shader cache: $(Format-Bytes $sSize)"
    $ui.TxtTotalSize.Text = "Total estimated: $(Format-Bytes $tot)"
}

function Test-ValidCleanupPath([string]$dirPath) {
    if ([string]::IsNullOrWhiteSpace($dirPath)) { return $false }
    $trimmed = $dirPath.TrimEnd('\')
    if ($trimmed -match '^[A-Za-z]:$' -or $trimmed.Length -lt 4) { return $false }
    if ($trimmed -eq $env:SystemRoot -or $trimmed -eq $env:UserProfile -or $trimmed -eq $env:LocalAppData -or $trimmed -eq $env:APPDATA) { return $false }
    return $true
}

function Clear-SafeDirectory([string]$dirPath, [bool]$dryRun) {
    if (-not (Test-ValidCleanupPath $dirPath)) {
        Write-GuiLog "[ERROR] Refused invalid or protected path: '$dirPath'"
        throw "Invalid or protected cleanup path: $dirPath"
    }
    $dirPath = $dirPath.TrimEnd('\')
    if (-not (Test-Path -LiteralPath $dirPath -ErrorAction SilentlyContinue)) {
        Write-GuiLog "[NOT FOUND] $dirPath"
        return
    }
    $rootItem = Get-Item -LiteralPath $dirPath -Force -ErrorAction Stop
    if ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        Write-GuiLog "[SKIP] Reparse point detected: $dirPath"
        return
    }
    if ($dryRun) {
        $previewSize = Get-SafeFolderSize @($dirPath)
        Write-GuiLog "[DRY-RUN] Would clear: $dirPath ($(Format-Bytes $previewSize))"
        return
    }

    $stats = @{ Files = 0; Bytes = [int64]0; Locked = 0 }

    $walk = {
        param([string]$cur, [hashtable]$st)
        if ($script:cancelRequested) { return }
        try {
            $children = Get-ChildItem -LiteralPath $cur -Force -ErrorAction Stop
        }
        catch {
            $st.Locked++
            return
        }
        foreach ($child in $children) {
            if ($script:cancelRequested) { return }
            if ($child.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($child.PSIsContainer) {
                & $walk $child.FullName $st
                try {
                    Remove-Item -LiteralPath $child.FullName -Force -ErrorAction Stop
                } catch {
                    $st.Locked++
                }
            } else {
                $len = [int64]$child.Length
                try {
                    Remove-Item -LiteralPath $child.FullName -Force -ErrorAction Stop
                    $st.Files++
                    $st.Bytes += $len
                } catch {
                    $st.Locked++
                }
            }
        }
        Do-UiEvents
    }

    & $walk $dirPath $stats
    $script:totalDeletedFiles += $stats.Files
    $script:totalRecoveredBytes += $stats.Bytes

    try {
        $rem = @(Get-ChildItem -LiteralPath $dirPath -Force -ErrorAction Stop)
        if ($rem.Count -eq 0) {
            Write-GuiLog "[OK] Cleared: $dirPath ($($stats.Files) files, $(Format-Bytes $stats.Bytes))"
        } else {
            Write-GuiLog "[PARTIAL] $dirPath - removed $($stats.Files) files ($(Format-Bytes $stats.Bytes)); $($rem.Count) items in use/protected"
        }
    }
    catch [System.UnauthorizedAccessException] {
        Write-GuiLog "[ERROR] Access denied verifying $dirPath : $($_.Exception.Message)"
        throw
    }
    catch {
        Write-GuiLog "[ERROR] Failed verifying $dirPath : $($_.Exception.Message)"
        throw
    }
}

function Run-Tasks([bool]$dryRun) {
    $tasks = @()
    if ($ui.ChkUserTemp.IsChecked) { $tasks += @{ Name='User Temp'; Act={ Clear-SafeDirectory $env:TEMP $dryRun } } }
    if ($ui.ChkRecent.IsChecked)   { $tasks += @{ Name='Recent Items'; Act={ Clear-SafeDirectory (Join-Path $env:APPDATA 'Microsoft\Windows\Recent') $dryRun } } }
    if ($ui.ChkPrefetch.IsChecked) { $tasks += @{ Name='Prefetch'; Act={ Clear-SafeDirectory (Join-Path $env:SystemRoot 'Prefetch') $dryRun } } }
    if ($ui.ChkSysTemp.IsChecked)  { $tasks += @{ Name='System Temp'; Act={ Clear-SafeDirectory (Join-Path $env:SystemRoot 'Temp') $dryRun } } }
    if ($ui.ChkWER.IsChecked)      { $tasks += @{ Name='WER & CrashDumps'; Act={ Clear-SafeDirectory (Join-Path $env:ProgramData 'Microsoft\Windows\WER') $dryRun; Clear-SafeDirectory (Join-Path $env:LocalAppData 'CrashDumps') $dryRun } } }
    if ($ui.ChkShader.IsChecked)   { $tasks += @{ Name='DirectX Shader Cache'; Act={ Clear-SafeDirectory (Join-Path $env:LocalAppData 'D3DSCache') $dryRun } } }
    if ($ui.ChkDelivery.IsChecked) { $tasks += @{ Name='Delivery Optimization'; Act={
        if ($dryRun) { Write-GuiLog '[DRY-RUN] Would clear Delivery Optimization Cache' }
        else {
            try {
                Delete-DeliveryOptimizationCache -Force -ErrorAction Stop
                Write-GuiLog '[OK] Delivery Optimization Cache cleared'
            } catch {
                Write-GuiLog "[ERROR] Delivery Optimization: $($_.Exception.Message)"
                throw
            }
        }
    } } }
    if ($ui.ChkStore.IsChecked)    { $tasks += @{ Name='Microsoft Store Cache'; Act={
        $wsApp = Get-Command wsreset.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $wsApp) {
            Write-GuiLog '[SKIP] wsreset.exe not found on this system'
            return
        }
        if ($dryRun) { Write-GuiLog "[DRY-RUN] Would run: $($wsApp.Source)" }
        else {
            try {
                Start-Process -FilePath $wsApp.Source -ErrorAction Stop
                Write-GuiLog "[OK] Launched $($wsApp.Source)"
            } catch {
                Write-GuiLog "[ERROR] Microsoft Store reset: $($_.Exception.Message)"
                throw
            }
        }
    } } }
    if ($ui.ChkDevTools.IsChecked) { $tasks += @{ Name='Developer Caches'; Act={
        foreach ($pair in @(@('pip','cache purge'), @('npm','cache clean --force'), @('pnpm','store prune'))) {
            if ($script:cancelRequested) { break }
            $app = Get-Command $pair[0] -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $app) {
                Write-GuiLog "[SKIP] $($pair[0]) not installed"
                continue
            }
            if ($dryRun) {
                Write-GuiLog "[DRY-RUN] Would run: $($app.Source) $($pair[1])"
            } else {
                $psi = [System.Diagnostics.ProcessStartInfo]::new()
                $psi.FileName = 'cmd.exe'
                $psi.Arguments = "/c `"`"$($app.Source)`" $($pair[1])`""
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow = $true
                $proc = [System.Diagnostics.Process]::Start($psi)
                if (-not $proc.WaitForExit(60000)) {
                    try { $proc.Kill() } catch {}
                    throw "$($pair[0]) timed out after 60s"
                }
                if ($proc.ExitCode -eq 0) {
                    Write-GuiLog "[OK] $($pair[0]) cache cleaned"
                } else {
                    throw "$($pair[0]) exited with code $($proc.ExitCode)"
                }
            }
        }
    } } }
    if ($ui.ChkCleanmgr.IsChecked) { $tasks += @{ Name='Disk Cleanup'; Act={
        $cmApp = Get-Command cleanmgr.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $cmApp) {
            Write-GuiLog '[SKIP] cleanmgr.exe not found on this system'
            return
        }
        if ($dryRun) { Write-GuiLog "[DRY-RUN] Would launch: $($cmApp.Source)" }
        else {
            try {
                Start-Process -FilePath $cmApp.Source -ErrorAction Stop
                Write-GuiLog "[OK] Launched $($cmApp.Source)"
            } catch {
                Write-GuiLog "[ERROR] Disk Cleanup: $($_.Exception.Message)"
                throw
            }
        }
    } } }
    if ($ui.ChkBrowsers.IsChecked) { $tasks += @{ Name='Browser Caches'; Act={
        foreach ($b in @(@('Google Chrome','chrome',(Join-Path $env:LocalAppData 'Google\Chrome\User Data')), @('Microsoft Edge','msedge',(Join-Path $env:LocalAppData 'Microsoft\Edge\User Data')), @('Brave','brave',(Join-Path $env:LocalAppData 'BraveSoftware\Brave-Browser\User Data')))) {
            if ($script:cancelRequested) { break }
            if (-not (Test-Path -LiteralPath $b[2] -ErrorAction SilentlyContinue)) { continue }
            if (Get-Process -Name $b[1] -ErrorAction SilentlyContinue) { Write-GuiLog "[SKIP] $($b[0]) is running ($($b[1]).exe)"; continue }
            Get-ChildItem -LiteralPath $b[2] -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Preferences') -ErrorAction SilentlyContinue } | ForEach-Object {
                if ($script:cancelRequested) { return }
                Clear-SafeDirectory (Join-Path $_.FullName 'Cache') $dryRun
                Clear-SafeDirectory (Join-Path $_.FullName 'Code Cache') $dryRun
            }
        }
        if (-not $script:cancelRequested) {
            $ffDir = Join-Path $env:LocalAppData 'Mozilla\Firefox\Profiles'
            if (Test-Path -LiteralPath $ffDir -ErrorAction SilentlyContinue) {
                if (Get-Process -Name 'firefox' -ErrorAction SilentlyContinue) { Write-GuiLog '[SKIP] Mozilla Firefox is running (firefox.exe)' }
                else { Get-ChildItem -LiteralPath $ffDir -Directory -ErrorAction SilentlyContinue | ForEach-Object { if (-not $script:cancelRequested) { Clear-SafeDirectory (Join-Path $_.FullName 'cache2') $dryRun } } }
            }
        }
    } } }
    if ($ui.ChkRecycle.IsChecked)  { $tasks += @{ Name='Recycle Bin'; Act={
        if ($dryRun) { Write-GuiLog '[DRY-RUN] Would empty Recycle Bin' }
        else {
            try {
                Clear-RecycleBin -Force -ErrorAction Stop
                Write-GuiLog '[OK] Recycle Bin emptied'
            } catch {
                Write-GuiLog "[ERROR] Recycle Bin: $($_.Exception.Message)"
                throw
            }
        }
    } } }

    if ($tasks.Count -eq 0) {
        Write-GuiLog 'No tasks selected.'
        return
    }

    $script:cancelRequested = $false
    $script:totalDeletedFiles = 0
    $script:totalRecoveredBytes = [int64]0
    $hadErrors = $false

    $ui.BtnDryRun.IsEnabled = $false
    $ui.BtnClean.IsEnabled = $false
    $ui.BtnRefresh.IsEnabled = $false
    $ui.BtnCancel.IsEnabled = $true
    $ui.ProgBar.Value = 0

    $modeLabel = if ($dryRun) { 'DRY-RUN' } else { 'LIVE CLEANUP' }
    Write-GuiLog "=== Started $modeLabel ($($tasks.Count) tasks) ==="

    try {
        for ($idx = 0; $idx -lt $tasks.Count; $idx++) {
            if ($script:cancelRequested) {
                Write-GuiLog "[CANCELLED] Operation cancelled by user before $($tasks[$idx].Name)."
                break
            }
            $t = $tasks[$idx]
            $ui.TxtStatus.Text = "Running: $($t.Name) ($($idx + 1)/$($tasks.Count))"
            Do-UiEvents

            try {
                Write-GuiLog "[START] $($t.Name)"
                & $t.Act
                if ($script:cancelRequested) {
                    Write-GuiLog "[CANCELLED] $($t.Name) interrupted by user."
                } else {
                    Write-GuiLog "[FINISHED] $($t.Name)"
                }
            }
            catch {
                $hadErrors = $true
                Write-GuiLog "[ERROR] $($t.Name): $($_.Exception.Message)"
            }

            $ui.ProgBar.Value = [math]::Round((($idx + 1) / $tasks.Count) * 100)
            Do-UiEvents
        }

        if ($script:cancelRequested) {
            $ui.TxtStatus.Text = 'Cancelled by user'
        } elseif ($hadErrors) {
            $ui.TxtStatus.Text = "$modeLabel completed with errors"
        } else {
            $ui.TxtStatus.Text = "$modeLabel Complete"
        }

        if (-not $dryRun) {
            Write-GuiLog ("Summary: Removed {0} files ({1} recovered)." -f $script:totalDeletedFiles, (Format-Bytes $script:totalRecoveredBytes))
            Update-Dashboard
        }
        Write-GuiLog "=== $modeLabel Finished ==="
    }
    catch {
        Write-GuiLog "[FATAL] $($_.Exception.Message)"
        $ui.TxtStatus.Text = 'Operation failed'
    }
    finally {
        $ui.BtnDryRun.IsEnabled = $true
        $ui.BtnClean.IsEnabled = $true
        $ui.BtnRefresh.IsEnabled = $true
        $ui.BtnCancel.IsEnabled = $false
        $script:cancelRequested = $false
    }
}

$ui.BtnRefresh.Add_Click({ Update-Dashboard })
$ui.BtnCancel.Add_Click({
    $script:cancelRequested = $true
    $ui.BtnCancel.IsEnabled = $false
    $ui.TxtStatus.Text = 'Cancelling...'
})
$ui.BtnSelectLow.Add_Click({
    foreach ($c in @($ui.ChkUserTemp,$ui.ChkRecent,$ui.ChkPrefetch,$ui.ChkSysTemp,$ui.ChkWER,$ui.ChkShader,$ui.ChkDelivery,$ui.ChkDevTools)) { $c.IsChecked = $true }
    foreach ($c in @($ui.ChkStore,$ui.ChkCleanmgr,$ui.ChkBrowsers,$ui.ChkRecycle)) { $c.IsChecked = $false }
})
$ui.BtnSelectNone.Add_Click({
    foreach ($c in @($ui.ChkUserTemp,$ui.ChkRecent,$ui.ChkPrefetch,$ui.ChkSysTemp,$ui.ChkWER,$ui.ChkShader,$ui.ChkDelivery,$ui.ChkStore,$ui.ChkDevTools,$ui.ChkCleanmgr,$ui.ChkBrowsers,$ui.ChkRecycle)) { $c.IsChecked = $false }
})
$ui.BtnDryRun.Add_Click({ Run-Tasks $true })
$ui.BtnClean.Add_Click({ Run-Tasks $false })

$win.Add_ContentRendered({ Update-Dashboard })
[void]$win.ShowDialog()
