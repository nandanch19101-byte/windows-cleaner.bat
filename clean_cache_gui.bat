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
if errorlevel 1 exit /b 1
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
        Width="920" Height="790" MinWidth="780" MinHeight="660"
        WindowStartupLocation="CenterScreen"
        Background="#040B06" Foreground="#ECFDF5"
        FontFamily="Segoe UI" FontSize="13">
    <Window.Resources>
        <LinearGradientBrush x:Key="BackdropBrush" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#030905" Offset="0.0"/>
            <GradientStop Color="#07160C" Offset="0.5"/>
            <GradientStop Color="#030A06" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="GlassCardBg" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#80122419" Offset="0.0"/>
            <GradientStop Color="#6A0A160F" Offset="0.55"/>
            <GradientStop Color="#780D1C13" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="GlassCardBorder" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#88D1FAE5" Offset="0.0"/>
            <GradientStop Color="#3834D399" Offset="0.28"/>
            <GradientStop Color="#16FFFFFF" Offset="0.65"/>
            <GradientStop Color="#666EE7B7" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="GlassPillBg" StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#561B3224" Offset="0.0"/>
            <GradientStop Color="#400E1C14" Offset="0.55"/>
            <GradientStop Color="#4C13251A" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="GlassPillHoverBg" StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#82234230" Offset="0.0"/>
            <GradientStop Color="#6C152B1E" Offset="0.55"/>
            <GradientStop Color="#761C3627" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="GlassPillBorder" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#6CD1FAE5" Offset="0.0"/>
            <GradientStop Color="#2634D399" Offset="0.45"/>
            <GradientStop Color="#4EA7F3D0" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="NeonGreenBrush" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#28FF8A" Offset="0.0"/>
            <GradientStop Color="#10F574" Offset="0.55"/>
            <GradientStop Color="#00D956" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="PrimaryBtnBg" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#CC10B981" Offset="0.0"/>
            <GradientStop Color="#CC059669" Offset="0.55"/>
            <GradientStop Color="#CC047857" Offset="1.0"/>
        </LinearGradientBrush>

        <LinearGradientBrush x:Key="PrimaryBtnBorder" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#AA6EE7B7" Offset="0.0"/>
            <GradientStop Color="#6610F574" Offset="1.0"/>
        </LinearGradientBrush>

        <Style TargetType="Button">
            <Setter Property="Background" Value="{StaticResource GlassPillBg}"/>
            <Setter Property="Foreground" Value="#F0FDF4"/>
            <Setter Property="BorderBrush" Value="{StaticResource GlassPillBorder}"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="15,8"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="BtnBorder"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="15" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="BtnBorder" Property="Opacity" Value="0.90"/>
                                <Setter TargetName="BtnBorder" Property="BorderBrush" Value="#AA6EE7B7"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="BtnBorder" Property="Opacity" Value="0.78"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="BtnBorder" Property="Opacity" Value="0.40"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="CheckBox">
            <Setter Property="Foreground" Value="#ECFDF5"/>
            <Setter Property="Margin" Value="0,0,0,6"/>
            <Setter Property="Padding" Value="14,7"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="VerticalContentAlignment" Value="Center"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="CheckBox">
                        <Border x:Name="Pill"
                                Background="{StaticResource GlassPillBg}"
                                BorderBrush="{StaticResource GlassPillBorder}"
                                BorderThickness="1"
                                CornerRadius="16"
                                Padding="{TemplateBinding Padding}">
                            <Grid>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="Auto"/>
                                </Grid.ColumnDefinitions>
                                <ContentPresenter Grid.Column="0" VerticalAlignment="Center" HorizontalAlignment="Left"/>
                                <Border x:Name="Badge" Grid.Column="1" Width="22" Height="22" CornerRadius="11"
                                        Margin="12,0,0,0" Background="#330A150E" BorderBrush="#4494A3B8" BorderThickness="1">
                                    <Path x:Name="CheckMark" Visibility="Collapsed"
                                          Data="M 4.5,10.5 L 8.5,14.5 L 15.5,6.5"
                                          Stroke="#031208" StrokeThickness="2.3"
                                          StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round"/>
                                </Border>
                            </Grid>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Badge" Property="Background" Value="{StaticResource NeonGreenBrush}"/>
                                <Setter TargetName="Badge" Property="BorderBrush" Value="#88A7F3D0"/>
                                <Setter TargetName="CheckMark" Property="Visibility" Value="Visible"/>
                                <Setter TargetName="Pill" Property="BorderBrush" Value="#6834D399"/>
                            </Trigger>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Pill" Property="Background" Value="{StaticResource GlassPillHoverBg}"/>
                                <Setter TargetName="Pill" Property="BorderBrush" Value="#99A7F3D0"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Pill" Property="Opacity" Value="0.45"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ScrollBar">
            <Setter Property="Width" Value="8"/>
            <Setter Property="MinWidth" Value="8"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ScrollBar">
                        <Border Background="#22050D08" CornerRadius="4" Margin="2,0,0,0">
                            <Track x:Name="PART_Track" IsDirectionReversed="True">
                                <Track.Thumb>
                                    <Thumb>
                                        <Thumb.Template>
                                            <ControlTemplate TargetType="Thumb">
                                                <Border x:Name="ThumbPill" Background="#4D34D399" CornerRadius="4" Margin="1"/>
                                                <ControlTemplate.Triggers>
                                                    <Trigger Property="IsMouseOver" Value="True">
                                                        <Setter TargetName="ThumbPill" Property="Background" Value="#8810F574"/>
                                                    </Trigger>
                                                </ControlTemplate.Triggers>
                                            </ControlTemplate>
                                        </Thumb.Template>
                                    </Thumb>
                                </Track.Thumb>
                            </Track>
                        </Border>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="ProgressBar">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ProgressBar">
                        <Border x:Name="PART_Track" CornerRadius="10"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="1" Padding="2">
                            <Grid ClipToBounds="True">
                                <Border x:Name="PART_Indicator" HorizontalAlignment="Left" CornerRadius="8">
                                    <Border.Background>
                                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                            <GradientStop Color="#059669" Offset="0.0"/>
                                            <GradientStop Color="#10F574" Offset="0.7"/>
                                            <GradientStop Color="#6EE7B7" Offset="1.0"/>
                                        </LinearGradientBrush>
                                    </Border.Background>
                                </Border>
                            </Grid>
                        </Border>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Background="{StaticResource BackdropBrush}">
        <!-- Ambient Emerald Glass Glow Layers -->
        <Grid IsHitTestVisible="False" ClipToBounds="True">
            <Ellipse Width="520" Height="520" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,-140,-120,0" Opacity="0.38">
                <Ellipse.Fill>
                    <RadialGradientBrush>
                        <GradientStop Color="#5510F574" Offset="0.0"/>
                        <GradientStop Color="#22059669" Offset="0.5"/>
                        <GradientStop Color="#00000000" Offset="1.0"/>
                    </RadialGradientBrush>
                </Ellipse.Fill>
                <Ellipse.Effect>
                    <BlurEffect Radius="70"/>
                </Ellipse.Effect>
            </Ellipse>
            <Ellipse Width="420" Height="420" HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="-140,0,0,-140" Opacity="0.28">
                <Ellipse.Fill>
                    <RadialGradientBrush>
                        <GradientStop Color="#4410F574" Offset="0.0"/>
                        <GradientStop Color="#18059669" Offset="0.5"/>
                        <GradientStop Color="#00000000" Offset="1.0"/>
                    </RadialGradientBrush>
                </Ellipse.Fill>
                <Ellipse.Effect>
                    <BlurEffect Radius="65"/>
                </Ellipse.Effect>
            </Ellipse>
            <Ellipse Width="340" Height="340" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="180,60,0,0" Opacity="0.22">
                <Ellipse.Fill>
                    <RadialGradientBrush>
                        <GradientStop Color="#4022FF88" Offset="0.0"/>
                        <GradientStop Color="#00000000" Offset="1.0"/>
                    </RadialGradientBrush>
                </Ellipse.Fill>
                <Ellipse.Effect>
                    <BlurEffect Radius="60"/>
                </Ellipse.Effect>
            </Ellipse>
        </Grid>

        <!-- Slow-Motion 60 FPS Matrix Rain Background -->
        <Canvas x:Name="MatrixCanvas" IsHitTestVisible="False" ClipToBounds="True" Opacity="0.52"/>

        <Grid Margin="18">
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="165"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <!-- Header -->
            <DockPanel Grid.Row="0" Margin="0,0,0,14">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <Border Width="44" Height="44" CornerRadius="12" Margin="0,0,13,0"
                            Background="{StaticResource GlassCardBg}"
                            BorderBrush="{StaticResource GlassCardBorder}" BorderThickness="1">
                        <Border.Effect>
                            <DropShadowEffect Color="#000000" BlurRadius="14" ShadowDepth="3" Opacity="0.5"/>
                        </Border.Effect>
                        <TextBlock Text="&gt;_" FontFamily="Cascadia Mono, Consolas" FontSize="19" FontWeight="Bold"
                                   Foreground="#10F574" HorizontalAlignment="Center" VerticalAlignment="Center">
                            <TextBlock.Effect>
                                <DropShadowEffect Color="#10F574" BlurRadius="10" ShadowDepth="0" Opacity="0.55"/>
                            </TextBlock.Effect>
                        </TextBlock>
                    </Border>
                    <StackPanel VerticalAlignment="Center">
                        <StackPanel Orientation="Horizontal">
                            <TextBlock Text="Windows " FontSize="22" FontWeight="Bold" Foreground="#F8FAFC"/>
                            <TextBlock Text="Cache &amp; Space Cleaner" FontSize="22" FontWeight="Bold" Foreground="#10F574"/>
                        </StackPanel>
                        <TextBlock Text="Fully Offline  •  Fast  •  Under 100 KB  •  No Bloat" FontSize="12" Foreground="#8CA898" Margin="0,2,0,0"/>
                    </StackPanel>
                </StackPanel>
                <Button x:Name="BtnRefresh" Content="Refresh Scan" HorizontalAlignment="Right" VerticalAlignment="Center"/>
            </DockPanel>

            <!-- System Dashboard -->
            <Border Grid.Row="1" Background="{StaticResource GlassCardBg}" BorderBrush="{StaticResource GlassCardBorder}"
                    BorderThickness="1" CornerRadius="18" Padding="16,14" Margin="0,0,0,12">
                <Border.Effect>
                    <DropShadowEffect Color="#000000" BlurRadius="18" ShadowDepth="4" Opacity="0.45"/>
                </Border.Effect>
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="*"/>
                    </Grid.ColumnDefinitions>
                    <StackPanel Grid.Column="0" Margin="0,0,12,0">
                        <TextBlock Text="SYSTEM INFORMATION" FontSize="11" FontWeight="Bold" Foreground="#10F574" Margin="0,0,0,6"/>
                        <TextBlock x:Name="TxtOS" Text="Windows: Scanning..." Foreground="#E2F2E8" Margin="0,2"/>
                        <TextBlock x:Name="TxtDisk" Text="Disk Free: Scanning..." Foreground="#E2F2E8" Margin="0,2"/>
                        <TextBlock x:Name="TxtCPU" Text="Processor: Scanning..." Foreground="#E2F2E8" Margin="0,2" TextTrimming="CharacterEllipsis"/>
                        <TextBlock x:Name="TxtRAM" Text="RAM: Scanning..." Foreground="#E2F2E8" Margin="0,2"/>
                    </StackPanel>
                    <StackPanel Grid.Column="1" Margin="12,0,0,0">
                        <TextBlock Text="POTENTIAL CLEANUP (LIVE SCAN)" FontSize="11" FontWeight="Bold" Foreground="#10F574" Margin="0,0,0,6"/>
                        <TextBlock x:Name="TxtTempSize" Text="Temporary &amp; system files: ..." Foreground="#E2F2E8" Margin="0,2"/>
                        <TextBlock x:Name="TxtBrowserSize" Text="Browser caches: ..." Foreground="#E2F2E8" Margin="0,2"/>
                        <TextBlock x:Name="TxtShaderSize" Text="DirectX shader cache: ..." Foreground="#E2F2E8" Margin="0,2"/>
                        <Border Margin="0,6,0,0" Padding="11,4" CornerRadius="12" HorizontalAlignment="Left"
                                Background="#3310F574" BorderBrush="#666EE7B7" BorderThickness="1">
                            <TextBlock x:Name="TxtTotalSize" Text="Total estimated: ..." FontWeight="Bold" Foreground="#10F574"/>
                        </Border>
                    </StackPanel>
                </Grid>
            </Border>

            <!-- Cleanup Options -->
            <Border Grid.Row="2" Background="{StaticResource GlassCardBg}" BorderBrush="{StaticResource GlassCardBorder}"
                    BorderThickness="1" CornerRadius="18" Padding="16,14" Margin="0,0,0,12">
                <Border.Effect>
                    <DropShadowEffect Color="#000000" BlurRadius="18" ShadowDepth="4" Opacity="0.45"/>
                </Border.Effect>
                <Grid>
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                    </Grid.RowDefinitions>
                    <DockPanel Grid.Row="0" Margin="0,0,0,10">
                        <TextBlock Text="SELECT CLEANUP TASKS" FontSize="11" FontWeight="Bold" Foreground="#10F574" VerticalAlignment="Center"/>
                        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                            <Button x:Name="BtnSelectLow" Content="Select Safe (Low Risk)" Padding="12,5" FontSize="11" Margin="0,0,8,0"/>
                            <Button x:Name="BtnSelectNone" Content="Clear Selection" Padding="12,5" FontSize="11"/>
                        </StackPanel>
                    </DockPanel>
                    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto">
                        <StackPanel Margin="0,0,6,0">
                            <CheckBox x:Name="ChkUserTemp" IsChecked="True" Content="[LOW] User Temp (%TEMP%)"/>
                            <CheckBox x:Name="ChkRecent" IsChecked="True" Content="[LOW] Recent Items List (.lnk shortcuts only)"/>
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
            <Grid Grid.Row="3" Margin="0,0,0,10">
                <ProgressBar x:Name="ProgBar" Height="20" Minimum="0" Maximum="100" Value="0"
                             Background="#6608140D" BorderBrush="{StaticResource GlassPillBorder}"/>
                <TextBlock x:Name="TxtStatus" Text="Ready" HorizontalAlignment="Center" VerticalAlignment="Center"
                           FontSize="11" FontWeight="Bold" Foreground="#FFFFFF">
                    <TextBlock.Effect>
                        <DropShadowEffect Color="#020804" BlurRadius="5" ShadowDepth="0" Opacity="0.95"/>
                    </TextBlock.Effect>
                </TextBlock>
            </Grid>

            <!-- Output Log -->
            <Border Grid.Row="4" Background="#A8030A06" BorderBrush="{StaticResource GlassCardBorder}"
                    BorderThickness="1" CornerRadius="16" Padding="6" Margin="0,0,0,12">
                <TextBox x:Name="TxtLog" IsReadOnly="True" TextWrapping="Wrap"
                         VerticalScrollBarVisibility="Auto" Background="Transparent" Foreground="#D1FAE5"
                         BorderThickness="0" FontFamily="Cascadia Mono, Consolas" FontSize="12" Padding="6"/>
            </Border>

            <!-- Action Buttons -->
            <DockPanel Grid.Row="5">
                <TextBlock x:Name="TxtLogPath" Text="Log: logs\" VerticalAlignment="Center" FontSize="11" Foreground="#6D8A78" TextTrimming="CharacterEllipsis" MaxWidth="420"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                    <Button x:Name="BtnCancel" Content="Cancel" Margin="0,0,10,0" Background="#667F1D1D" BorderBrush="#88F87171" IsEnabled="False"/>
                    <Button x:Name="BtnDryRun" Content="Dry Run (Preview)" Margin="0,0,10,0"/>
                    <Button x:Name="BtnClean" Content="Clean Selected" Background="{StaticResource PrimaryBtnBg}" BorderBrush="{StaticResource PrimaryBtnBorder}" FontWeight="Bold">
                        <Button.Effect>
                            <DropShadowEffect Color="#10F574" BlurRadius="14" ShadowDepth="0" Opacity="0.35"/>
                        </Button.Effect>
                    </Button>
                </StackPanel>
            </DockPanel>
        </Grid>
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
foreach ($n in @('MatrixCanvas','BtnRefresh','BtnSelectLow','BtnSelectNone','BtnCancel','BtnDryRun','BtnClean','TxtOS','TxtDisk','TxtCPU','TxtRAM','TxtTempSize','TxtBrowserSize','TxtShaderSize','TxtTotalSize','ProgBar','TxtStatus','TxtLog','TxtLogPath','ChkUserTemp','ChkRecent','ChkPrefetch','ChkSysTemp','ChkWER','ChkShader','ChkDelivery','ChkStore','ChkDevTools','ChkCleanmgr','ChkBrowsers','ChkRecycle')) {
    $ui[$n] = $win.FindName($n)
}

$script:cancelRequested = $false
$script:diskLogAvailable = $true
$script:logWriteWarned = $false
$script:totalDeletedFiles = 0
$script:totalDeletedFolders = 0
$script:totalRecoveredBytes = [int64]0
$script:removedFilesLog = [System.Collections.Generic.List[string]]::new()
$script:removedFoldersLog = [System.Collections.Generic.List[string]]::new()
$script:matrixHandler = $null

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

function Write-RemovedItemsLog {
    $ts = Get-Date -Format 'HH:mm:ss'
    $allLines = [System.Collections.Generic.List[string]]::new()
    $allLines.Add("[$ts] --- Removed Files & Folders Log ---")
    $allLines.Add("[$ts] Removed Folders ($($script:removedFoldersLog.Count)):")
    if ($script:removedFoldersLog.Count -eq 0) {
        $allLines.Add("[$ts]   (none)")
    } else {
        foreach ($d in $script:removedFoldersLog) { $allLines.Add("[$ts]   [DIR]  $d") }
    }
    $allLines.Add("[$ts] Removed Files ($($script:removedFilesLog.Count)):")
    if ($script:removedFilesLog.Count -eq 0) {
        $allLines.Add("[$ts]   (none)")
    } else {
        foreach ($f in $script:removedFilesLog) { $allLines.Add("[$ts]   [FILE] $f") }
    }

    if ($script:diskLogAvailable -and $logFile) {
        try {
            Add-Content -LiteralPath $logFile -Value $allLines -ErrorAction Stop
        } catch {
            Write-GuiLog "[WARN] Failed writing removed items list to log file: $($_.Exception.Message)"
        }
    }

    $maxGuiItems = 1500
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine("[$ts] --- Removed Files & Folders Log ---")
    [void]$sb.AppendLine("[$ts] Removed Folders ($($script:removedFoldersLog.Count)):")
    if ($script:removedFoldersLog.Count -eq 0) {
        [void]$sb.AppendLine("[$ts]   (none)")
    } else {
        $dirLimit = [math]::Min($script:removedFoldersLog.Count, $maxGuiItems)
        for ($i = 0; $i -lt $dirLimit; $i++) {
            [void]$sb.AppendLine("[$ts]   [DIR]  $($script:removedFoldersLog[$i])")
        }
        if ($script:removedFoldersLog.Count -gt $maxGuiItems) {
            [void]$sb.AppendLine("[$ts]   ... and $($script:removedFoldersLog.Count - $maxGuiItems) more folders (full list saved in log file)")
        }
    }
    [void]$sb.AppendLine("[$ts] Removed Files ($($script:removedFilesLog.Count)):")
    if ($script:removedFilesLog.Count -eq 0) {
        [void]$sb.AppendLine("[$ts]   (none)")
    } else {
        $fileLimit = [math]::Min($script:removedFilesLog.Count, $maxGuiItems)
        for ($i = 0; $i -lt $fileLimit; $i++) {
            [void]$sb.AppendLine("[$ts]   [FILE] $($script:removedFilesLog[$i])")
        }
        if ($script:removedFilesLog.Count -gt $maxGuiItems) {
            [void]$sb.AppendLine("[$ts]   ... and $($script:removedFilesLog.Count - $maxGuiItems) more files (full list saved in log file)")
        }
    }

    $textBlock = $sb.ToString()
    $win.Dispatcher.Invoke([action]{
        $ui.TxtLog.AppendText($textBlock)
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

function Get-RecentShortcutItems([string]$recentDir) {
    if (-not $recentDir -or -not (Test-Path -LiteralPath $recentDir -ErrorAction SilentlyContinue)) { return @() }
    $item = Get-Item -LiteralPath $recentDir -Force -ErrorAction SilentlyContinue
    if (-not $item -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return @() }
    return @(Get-ChildItem -LiteralPath $recentDir -Filter '*.lnk' -File -Force -ErrorAction SilentlyContinue |
        Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) })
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

    $tempPaths = @($env:TEMP, (Join-Path $env:SystemRoot 'Temp'), (Join-Path $env:SystemRoot 'Prefetch'), (Join-Path $env:ProgramData 'Microsoft\Windows\WER'), (Join-Path $env:LocalAppData 'CrashDumps'))
    $recentShortcuts = Get-RecentShortcutItems (Join-Path $env:APPDATA 'Microsoft\Windows\Recent')
    [int64]$recentSize = 0
    foreach ($rf in $recentShortcuts) { $recentSize += [int64]$rf.Length }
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

    $tSize = (Get-SafeFolderSize $tempPaths) + $recentSize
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

    $stats = @{ Files = 0; Folders = 0; Bytes = [int64]0; Locked = 0 }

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
                    if ($child.Attributes -band [IO.FileAttributes]::ReadOnly) {
                        [IO.File]::SetAttributes($child.FullName, ($child.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)))
                    }
                    [IO.Directory]::Delete($child.FullName, $false)
                    $st.Folders++
                    $script:removedFoldersLog.Add($child.FullName)
                } catch {
                    $st.Locked++
                }
            } else {
                $len = [int64]$child.Length
                try {
                    if ($child.Attributes -band [IO.FileAttributes]::ReadOnly) {
                        [IO.File]::SetAttributes($child.FullName, ($child.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)))
                    }
                    [IO.File]::Delete($child.FullName)
                    $st.Files++
                    $st.Bytes += $len
                    $script:removedFilesLog.Add($child.FullName)
                } catch {
                    $st.Locked++
                }
            }
        }
        Do-UiEvents
    }

    & $walk $dirPath $stats
    $script:totalDeletedFiles += $stats.Files
    $script:totalDeletedFolders += $stats.Folders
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

function Clear-RecentShortcuts([bool]$dryRun) {
    $recentDir = Join-Path $env:APPDATA 'Microsoft\Windows\Recent'
    if (-not (Test-ValidCleanupPath $recentDir)) {
        Write-GuiLog "[ERROR] Refused invalid or protected path: '$recentDir'"
        throw "Invalid or protected cleanup path: $recentDir"
    }
    if (-not (Test-Path -LiteralPath $recentDir -ErrorAction SilentlyContinue)) {
        Write-GuiLog "[NOT FOUND] $recentDir"
        return
    }
    $rootItem = Get-Item -LiteralPath $recentDir -Force -ErrorAction Stop
    if ($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        Write-GuiLog "[SKIP] Reparse point detected: $recentDir"
        return
    }
    $lnkFiles = Get-RecentShortcutItems $recentDir
    if ($dryRun) {
        [int64]$previewBytes = 0
        foreach ($f in $lnkFiles) { $previewBytes += [int64]$f.Length }
        Write-GuiLog "[DRY-RUN] Would remove $($lnkFiles.Count) recent .lnk shortcut(s) from $recentDir ($(Format-Bytes $previewBytes))"
        return
    }
    $removed = 0
    [int64]$bytes = 0
    $locked = 0
    foreach ($f in $lnkFiles) {
        if ($script:cancelRequested) { break }
        $len = [int64]$f.Length
        try {
            if ($f.Attributes -band [IO.FileAttributes]::ReadOnly) {
                [IO.File]::SetAttributes($f.FullName, ($f.Attributes -band (-bnot [IO.FileAttributes]::ReadOnly)))
            }
            [IO.File]::Delete($f.FullName)
            $removed++
            $bytes += $len
            $script:removedFilesLog.Add($f.FullName)
        } catch {
            $locked++
        }
    }
    $script:totalDeletedFiles += $removed
    $script:totalRecoveredBytes += $bytes
    if ($locked -eq 0) {
        Write-GuiLog "[OK] Removed $removed recent .lnk shortcut(s) ($(Format-Bytes $bytes)); pinned Quick Access and Jump Lists preserved"
    } else {
        Write-GuiLog "[PARTIAL] Removed $removed recent .lnk shortcut(s) ($(Format-Bytes $bytes)); $locked shortcut(s) in use/protected"
    }
}

function Run-Tasks([bool]$dryRun) {
    $tasks = @()
    if ($ui.ChkUserTemp.IsChecked) { $tasks += @{ Name='User Temp'; Act={ Clear-SafeDirectory $env:TEMP $dryRun } } }
    if ($ui.ChkRecent.IsChecked)   { $tasks += @{ Name='Recent Items'; Act={ Clear-RecentShortcuts $dryRun } } }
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
        $failures = [System.Collections.Generic.List[string]]::new()
        foreach ($pair in @(@('pip','cache purge'), @('npm','cache clean --force'), @('pnpm','store prune'))) {
            if ($script:cancelRequested) { break }
            $toolName = $pair[0]
            $toolArgs = $pair[1]
            $app = Get-Command $toolName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $app) {
                Write-GuiLog "[SKIP] $toolName not installed"
                continue
            }
            if ($dryRun) {
                Write-GuiLog "[DRY-RUN] Would run: $($app.Source) $toolArgs"
                continue
            }
            try {
                $psi = [System.Diagnostics.ProcessStartInfo]::new()
                $psi.FileName = 'cmd.exe'
                $psi.Arguments = "/c `"`"$($app.Source)`" $toolArgs <nul`""
                $psi.UseShellExecute = $false
                $psi.CreateNoWindow = $true
                $proc = [System.Diagnostics.Process]::Start($psi)
                $elapsed = 0
                while (-not $proc.WaitForExit(200)) {
                    Do-UiEvents
                    if ($script:cancelRequested) {
                        try { $proc.Kill() } catch {}
                        break
                    }
                    $elapsed += 200
                    if ($elapsed -ge 60000) {
                        try { $proc.Kill() } catch {}
                        $msg = "$toolName timed out after 60s"
                        Write-GuiLog "[ERROR] $msg"
                        $failures.Add($msg)
                        break
                    }
                }
                if (-not $script:cancelRequested -and $elapsed -lt 60000) {
                    if ($proc.ExitCode -eq 0) {
                        Write-GuiLog "[OK] $toolName cache cleaned"
                    } else {
                        $msg = "$toolName exited with code $($proc.ExitCode)"
                        Write-GuiLog "[ERROR] $msg"
                        $failures.Add($msg)
                    }
                }
            } catch {
                $msg = "$toolName failed: $($_.Exception.Message)"
                Write-GuiLog "[ERROR] $msg"
                $failures.Add($msg)
            }
        }
        if (-not $dryRun -and -not $script:cancelRequested -and $failures.Count -gt 0) {
            throw ("Developer tool cache cleanup failed: " + ($failures -join '; '))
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
        $rbCount = $null
        try {
            $rbFolder = (New-Object -ComObject Shell.Application).NameSpace(10)
            if ($rbFolder) { $rbCount = $rbFolder.Items().Count }
        } catch {}
        if ($rbCount -eq 0) {
            Write-GuiLog '[SKIP] Recycle Bin is already empty'
            return
        }
        if ($dryRun) {
            $countNote = if ($null -ne $rbCount) { " ($rbCount item(s))" } else { '' }
            Write-GuiLog "[DRY-RUN] Would empty Recycle Bin$countNote"
        } else {
            try {
                $prevProg = $ProgressPreference
                $ProgressPreference = 'SilentlyContinue'
                try {
                    Clear-RecycleBin -Force -ErrorAction Stop
                } finally {
                    $ProgressPreference = $prevProg
                }
                Write-GuiLog '[OK] Recycle Bin emptied'
            } catch {
                $nowEmpty = $false
                try {
                    $rbAfter = (New-Object -ComObject Shell.Application).NameSpace(10)
                    if ($rbAfter -and $rbAfter.Items().Count -eq 0) { $nowEmpty = $true }
                } catch {}
                if ($nowEmpty -and ($_.Exception.Message -match 'cannot find the path|empty|does not exist')) {
                    Write-GuiLog '[SKIP] Recycle Bin is already empty'
                    return
                }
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
    $script:totalDeletedFolders = 0
    $script:totalRecoveredBytes = [int64]0
    $script:removedFilesLog.Clear()
    $script:removedFoldersLog.Clear()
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
            Write-GuiLog ("Summary: Removed {0} files and {1} folders ({2} recovered)." -f $script:totalDeletedFiles, $script:totalDeletedFolders, (Format-Bytes $script:totalRecoveredBytes))
            Write-RemovedItemsLog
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

function Initialize-MatrixRain {
    try {
        if (-not $ui.MatrixCanvas) { return }
        $renderTier = ([System.Windows.Media.RenderCapability]::Tier -shr 16)
        if ($renderTier -lt 1) {
            $ui.MatrixCanvas.Visibility = 'Collapsed'
            return
        }
        $script:matrixClock = [System.Diagnostics.Stopwatch]::StartNew()
        $null = [System.Windows.Media.BitmapCache]::new()

        $glyphs = '0123456789ABCDEF$+-*/=%#&@><|'.ToCharArray()
        $rng = [System.Random]::new()

        $brushNear = [System.Windows.Media.LinearGradientBrush]::new()
        $brushNear.StartPoint = [System.Windows.Point]::new(0, 0)
        $brushNear.EndPoint = [System.Windows.Point]::new(0, 1)
        $brushNear.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#00059669'), 0.0))
        $brushNear.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#38059669'), 0.45))
        $brushNear.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#AA10F574'), 0.82))
        $brushNear.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#EE4ADE80'), 0.94))
        $brushNear.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#FFE8FFF2'), 1.0))
        $brushNear.Freeze()

        $brushFar = [System.Windows.Media.LinearGradientBrush]::new()
        $brushFar.StartPoint = [System.Windows.Point]::new(0, 0)
        $brushFar.EndPoint = [System.Windows.Point]::new(0, 1)
        $brushFar.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#00059669'), 0.0))
        $brushFar.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#24059669'), 0.5))
        $brushFar.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#7010F574'), 0.88))
        $brushFar.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.ColorConverter]::ConvertFromString('#AA6EE7B7'), 1.0))
        $brushFar.Freeze()

        $fontFamily = [System.Windows.Media.FontFamily]::new('Consolas, Cascadia Mono')
        $script:matrixCols = [System.Collections.Generic.List[hashtable]]::new()
        $colCount = 42
        for ($c = 0; $c -lt $colCount; $c++) {
            $isNear = (($c % 2) -eq 0)
            $rows = if ($isNear) { $rng.Next(13, 19) } else { $rng.Next(11, 16) }
            $sb = [System.Text.StringBuilder]::new()
            for ($r = 0; $r -lt $rows; $r++) {
                if ($r -gt 0) { [void]$sb.Append("`n") }
                [void]$sb.Append($glyphs[$rng.Next(0, $glyphs.Length)])
            }
            $tb = [System.Windows.Controls.TextBlock]::new()
            $tb.Text = $sb.ToString()
            $tb.FontFamily = $fontFamily
            $tb.FontSize = if ($isNear) { 15 } else { 12 }
            $tb.LineStackingStrategy = [System.Windows.LineStackingStrategy]::BlockLineHeight
            $tb.LineHeight = if ($isNear) { 17 } else { 14 }
            $tb.Foreground = if ($isNear) { $brushNear } else { $brushFar }
            $tb.CacheMode = [System.Windows.Media.BitmapCache]::new()

            $colHeight = [double]($rows * $tb.LineHeight)
            $startY = ($rng.NextDouble() * (840.0 + $colHeight)) - $colHeight
            $tt = [System.Windows.Media.TranslateTransform]::new(0, $startY)
            $tb.RenderTransform = $tt

            [System.Windows.Controls.Canvas]::SetLeft($tb, ($c * 36) + $rng.Next(-4, 5))
            [void]$ui.MatrixCanvas.Children.Add($tb)

            $speed = if ($isNear) { 18.0 + ($rng.NextDouble() * 10.0) } else { 10.0 + ($rng.NextDouble() * 7.0) }
            $script:matrixCols.Add(@{
                Transform = $tt
                Y = $startY
                Speed = $speed
                Height = $colHeight
            })
        }

        $script:matrixLastMs = $script:matrixClock.Elapsed.TotalMilliseconds
        $script:matrixMinStepMs = 1000.0 / 60.0
        $script:matrixHandler = [System.EventHandler]{
            param($s, $e)
            $nowMs = $script:matrixClock.Elapsed.TotalMilliseconds
            $elapsedMs = $nowMs - $script:matrixLastMs
            if ($elapsedMs -lt $script:matrixMinStepMs) { return }
            $script:matrixLastMs = $nowMs
            $dt = [math]::Min($elapsedMs / 1000.0, 0.1)
            $maxH = if ($ui.MatrixCanvas.ActualHeight -gt 100) { $ui.MatrixCanvas.ActualHeight } else { 820.0 }
            foreach ($col in $script:matrixCols) {
                $ny = $col.Y + ($col.Speed * $dt)
                if ($ny -gt $maxH) {
                    $ny = -($col.Height)
                }
                $col.Y = $ny
                $col.Transform.Y = $ny
            }
        }
        [System.Windows.Media.CompositionTarget]::add_Rendering($script:matrixHandler)
    }
    catch {
        try {
            if ($script:matrixHandler) {
                [System.Windows.Media.CompositionTarget]::remove_Rendering($script:matrixHandler)
                $script:matrixHandler = $null
            }
            if ($ui.MatrixCanvas) {
                $ui.MatrixCanvas.Children.Clear()
                $ui.MatrixCanvas.Visibility = 'Collapsed'
            }
        } catch {}
    }
}

$win.Add_SourceInitialized({
    try {
        Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class DwmGlassTitle { [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int val, int size); }' -ErrorAction Stop
        $hwnd = [System.Windows.Interop.WindowInteropHelper]::new($win).Handle
        if ($hwnd -ne [IntPtr]::Zero) {
            $dark = 1
            [void][DwmGlassTitle]::DwmSetWindowAttribute($hwnd, 20, [ref]$dark, 4)
            $caption = 0x00070D05
            [void][DwmGlassTitle]::DwmSetWindowAttribute($hwnd, 35, [ref]$caption, 4)
            $border = 0x002B5939
            [void][DwmGlassTitle]::DwmSetWindowAttribute($hwnd, 34, [ref]$border, 4)
        }
    } catch {}
})
$win.Add_Closed({
    try {
        if ($script:matrixHandler) {
            [System.Windows.Media.CompositionTarget]::remove_Rendering($script:matrixHandler)
            $script:matrixHandler = $null
        }
    } catch {}
})
$win.Add_ContentRendered({
    Initialize-MatrixRain
    Update-Dashboard
})
[void]$win.ShowDialog()
