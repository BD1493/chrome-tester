<#
.SYNOPSIS
    GUI Multi-Browser (Chrome, Edge, Bing) Environment & Conflict Testing Utility
.DESCRIPTION
    Provides a native Windows WPF graphical interface to launch isolated Chrome or Edge
    test environments (Normal or Incognito/InPrivate), open Bing sessions, generate custom
    Desktop shortcuts, simulate platform/extension and profile lock/corruption conflicts,
    and perform a one-click wipe of all test artifacts.
#>

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$baseTempDir = Join-Path $env:TEMP "BrowserTestEnv"
$desktopPath = [Environment]::GetFolderPath("Desktop")
$quote = [char]34

# Detect installed browser paths (x64 and x86 fallbacks)
$chromeCandidates = @(
    "C:\Program Files\Google\Chrome\Application\chrome.exe",
    "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
)
$edgeCandidates = @(
    "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
)

$chromePath = $chromeCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
$edgePath   = $edgeCandidates   | Where-Object { Test-Path $_ } | Select-Object -First 1

# --- WPF XAML Layout ---
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Multi-Browser Environment &amp; Conflict Testing Utility"
        Height="610" Width="540"
        WindowStartupLocation="CenterScreen"
        ResizeMode="CanMinimize"
        Background="#1E1E2E" Foreground="#CDD6F4" FontFamily="Segoe UI">
    <Window.Resources>
        <Style TargetType="GroupBox">
            <Setter Property="BorderBrush" Value="#45475A"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Margin" Value="0,0,0,10"/>
            <Setter Property="Padding" Value="8"/>
            <Setter Property="Foreground" Value="#89B4FA"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
        </Style>
        <Style TargetType="RadioButton">
            <Setter Property="Foreground" Value="#CDD6F4"/>
            <Setter Property="FontWeight" Value="Normal"/>
            <Setter Property="Margin" Value="0,3,15,3"/>
        </Style>
        <Style TargetType="CheckBox">
            <Setter Property="Foreground" Value="#CDD6F4"/>
            <Setter Property="FontWeight" Value="Normal"/>
            <Setter Property="Margin" Value="0,3,0,3"/>
        </Style>
        <Style TargetType="Button">
            <Setter Property="Background" Value="#313244"/>
            <Setter Property="Foreground" Value="#CDD6F4"/>
            <Setter Property="BorderBrush" Value="#585B70"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="10,7"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
        </Style>
    </Window.Resources>

    <Grid Margin="16">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>

        <!-- Header -->
        <StackPanel Grid.Row="0" Margin="0,0,0,12">
            <TextBlock Text="Multi-Browser Environment &amp; Conflict Tester" FontSize="18" FontWeight="Bold" Foreground="#89B4FA"/>
            <TextBlock Text="Isolated testing for Chrome, Edge, and Bing without affecting your primary profile." FontSize="12" Foreground="#A6ADC8"/>
        </StackPanel>

        <!-- 1. Target Browser Selection -->
        <GroupBox Grid.Row="1" Header="1. Target Browser / Mode">
            <StackPanel Orientation="Horizontal">
                <RadioButton Name="rbChrome" Content="Google Chrome" IsChecked="True"/>
                <RadioButton Name="rbEdge" Content="Microsoft Edge"/>
                <RadioButton Name="rbBing" Content="Bing Session (bing.com)"/>
            </StackPanel>
        </GroupBox>

        <!-- 2. Test Scenario -->
        <GroupBox Grid.Row="2" Header="2. Test Scenario">
            <StackPanel>
                <RadioButton Name="rbCleanDirect" Content="Direct Launch: Clean Isolated Profile (No Shortcut)" IsChecked="True"/>
                <RadioButton Name="rbCleanShortcut" Content="Create Desktop Shortcut: Clean Profile (Extensions Disabled)"/>
                <RadioButton Name="rbConflictDirect" Content="Direct Launch: Extension &amp; Platform Conflict Mode (CrOS UA + No GPU)"/>
                <RadioButton Name="rbConflictShortcut" Content="Create Desktop Shortcut: Extension &amp; Platform Conflict Mode"/>
                <RadioButton Name="rbProfileConflict" Content="Direct Launch: Local Profile Conflict Test (Locked &amp; Corrupt JSON)"/>
            </StackPanel>
        </GroupBox>

        <!-- 3. Session Options & Naming -->
        <GroupBox Grid.Row="3" Header="3. Session Options &amp; Custom Naming">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>

                <TextBlock Grid.Row="0" Grid.Column="0" Text="Window Mode:" VerticalAlignment="Center" Margin="0,0,10,6" Foreground="#CDD6F4" FontWeight="Normal"/>
                <StackPanel Grid.Row="0" Grid.Column="1" Orientation="Horizontal" Margin="0,0,0,6">
                    <RadioButton Name="rbNormal" Content="Normal Window" IsChecked="True"/>
                    <RadioButton Name="rbPrivate" Content="Incognito / InPrivate"/>
                </StackPanel>

                <TextBlock Grid.Row="1" Grid.Column="0" Text="Profile / Shortcut Name:" VerticalAlignment="Center" Margin="0,0,10,6" Foreground="#CDD6F4" FontWeight="Normal"/>
                <TextBox Grid.Row="1" Grid.Column="1" Name="txtSessionName" Background="#313244" Foreground="#CDD6F4" BorderBrush="#585B70" Padding="5,3" Margin="0,0,0,6"/>

                <CheckBox Grid.Row="2" Grid.Column="1" Name="chkAutoClean" Content="Auto-delete profile folder when browser closes (Direct Launch only)" IsChecked="True"/>
            </Grid>
        </GroupBox>

        <!-- 4. Action Buttons -->
        <Grid Grid.Row="4" Margin="0,2,0,10">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="2*"/>
                <ColumnDefinition Width="10"/>
                <ColumnDefinition Width="1.2*"/>
            </Grid.ColumnDefinitions>
            <Button Grid.Column="0" Name="btnExecute" Content="Run Selected Action" Background="#89B4FA" Foreground="#11111B" FontWeight="Bold"/>
            <Button Grid.Column="2" Name="btnWipe" Content="One-Click Wipe All" Background="#F38BA8" Foreground="#11111B" FontWeight="Bold"/>
        </Grid>

        <!-- 5. Status Console -->
        <GroupBox Grid.Row="5" Header="Activity Log" Margin="0">
            <TextBox Name="txtLog" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
                     Background="#11111B" Foreground="#A6E3A1" BorderThickness="0" FontFamily="Consolas" FontSize="11"/>
        </GroupBox>
    </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

# Bind UI Controls
$rbChrome           = $window.FindName("rbChrome")
$rbEdge             = $window.FindName("rbEdge")
$rbBing             = $window.FindName("rbBing")
$rbCleanDirect      = $window.FindName("rbCleanDirect")
$rbCleanShortcut    = $window.FindName("rbCleanShortcut")
$rbConflictDirect   = $window.FindName("rbConflictDirect")
$rbConflictShortcut = $window.FindName("rbConflictShortcut")
$rbProfileConflict  = $window.FindName("rbProfileConflict")
$rbNormal           = $window.FindName("rbNormal")
$rbPrivate          = $window.FindName("rbPrivate")
$txtSessionName     = $window.FindName("txtSessionName")
$chkAutoClean       = $window.FindName("chkAutoClean")
$btnExecute         = $window.FindName("btnExecute")
$btnWipe            = $window.FindName("btnWipe")
$txtLog             = $window.FindName("txtLog")

function Write-GuiLog {
    param ([string]$Message)
    $timestamp = Get-Date -Format "HH:mm:ss"
    $txtLog.AppendText("[$timestamp] $Message`r`n")
    $txtLog.ScrollToEnd()
}

function Update-DefaultName {
    $prefix = if ($rbChrome.IsChecked) { "ChromeTest" } elseif ($rbEdge.IsChecked) { "EdgeTest" } else { "BingTest" }
    $txtSessionName.Text = "${prefix}_" + (Get-Date -Format "HHmmss")
}

# Initialize default name & update when browser selection changes
Update-DefaultName
$rbChrome.Add_Checked({ Update-DefaultName })
$rbEdge.Add_Checked({ Update-DefaultName })
$rbBing.Add_Checked({ Update-DefaultName })

# Disable unavailable browsers automatically
if (-not $chromePath) {
    $rbChrome.IsEnabled = $false
    $rbChrome.Content = "Google Chrome (Not Found)"
    if ($edgePath) { $rbEdge.IsChecked = $true }
}
if (-not $edgePath) {
    $rbEdge.IsEnabled = $false
    $rbEdge.Content = "Microsoft Edge (Not Found)"
}

function Get-SelectedBrowserInfo {
    if ($rbChrome.IsChecked) {
        if (-not $chromePath) { return $null }
        return @{
            Name        = "Chrome"
            ExePath     = $chromePath
            PrivateFlag = "--incognito"
            StartupUrl  = ""
        }
    }
    elseif ($rbEdge.IsChecked) {
        if (-not $edgePath) { return $null }
        return @{
            Name        = "Edge"
            ExePath     = $edgePath
            PrivateFlag = "--inprivate"
            StartupUrl  = ""
        }
    }
    else {
        $chosenExe = if ($edgePath) { $edgePath } elseif ($chromePath) { $chromePath } else { $null }
        if (-not $chosenExe) { return $null }
        $isEdge = $chosenExe -like "*msedge.exe"
        return @{
            Name        = "Bing"
            ExePath     = $chosenExe
            PrivateFlag = if ($isEdge) { "--inprivate" } else { "--incognito" }
            StartupUrl  = "https://www.bing.com"
        }
    }
}

function New-BrowserTestShortcut {
    param (
        [hashtable]$Browser,
        [string]$ShortcutName,
        [string]$Arguments
    )
    $shortcutFile = Join-Path $desktopPath "$ShortcutName.lnk"
    $wshShell = New-Object -ComObject WScript.Shell
    $shortcut = $wshShell.CreateShortcut($shortcutFile)
    $shortcut.TargetPath = $Browser.ExePath
    $shortcut.Arguments = $Arguments
    $shortcut.WorkingDirectory = Split-Path $Browser.ExePath
    $shortcut.Description = "Isolated $($Browser.Name) Test Environment ($ShortcutName)"
    $shortcut.Save()

    Write-GuiLog "Shortcut created on Desktop: $shortcutFile"
    [System.Windows.MessageBox]::Show("Desktop shortcut '$ShortcutName.lnk' created successfully.", "Shortcut Created", "OK", "Information") | Out-Null
}

function Invoke-IsolatedBrowserAsync {
    param (
        [hashtable]$Browser,
        [string]$ProfileDir,
        [string[]]$FlagList,
        [bool]$AutoClean
    )
    $userDataArg = "--user-data-dir=" + $quote + $ProfileDir + $quote
    $allArgs = @($userDataArg) + $FlagList
    if (-not [string]::IsNullOrWhiteSpace($Browser.StartupUrl)) {
        $allArgs += $Browser.StartupUrl
    }

    Write-GuiLog "Launching $($Browser.Name)..."
    Write-GuiLog "Flags: $($allArgs -join ' ')"

    if ($AutoClean) {
        Write-GuiLog "Auto-cleanup enabled: Close the browser window to wipe '$ProfileDir'."
        $proc = Start-Process -FilePath $Browser.ExePath -ArgumentList $allArgs -PassThru
        $proc.EnableRaisingEvents = $true
        $proc.add_Exited({
            Start-Sleep -Seconds 1
            if (Test-Path $ProfileDir) {
                Remove-Item -Path $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
            }
            $window.Dispatcher.Invoke([Action]{
                Write-GuiLog "Browser closed. Wiped temporary profile: $ProfileDir"
            })
        })
    } else {
        Start-Process -FilePath $Browser.ExePath -ArgumentList $allArgs | Out-Null
        Write-GuiLog "Launched persistent test profile at: $ProfileDir"
    }
}

function Invoke-ProfileConflictAsync {
    param (
        [hashtable]$Browser,
        [string]$ProfileDir
    )
    $defaultSubDir = Join-Path $ProfileDir "Default"
    New-Item -Path $defaultSubDir -ItemType Directory -Force | Out-Null

    # Write malformed JSON to simulate corrupted Preferences
    $prefFile = Join-Path $defaultSubDir "Preferences"
    Set-Content -Path $prefFile -Value "{CORRUPTED_PROFILE_SIMULATION_DATA" -Force

    # Hold exclusive lock on lockfile
    $lockPath = Join-Path $ProfileDir "lockfile"
    $fileStream = [System.IO.File]::Open($lockPath, [System.IO.FileMode]::OpenOrCreate, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)

    Write-GuiLog "Simulating locked & corrupted profile for $($Browser.Name)..."
    Write-GuiLog "Close the browser dialog/window to release lock and clean up."

    $userDataArg = "--user-data-dir=" + $quote + $ProfileDir + $quote
    $conflictArgs = @($userDataArg, "--no-first-run", "--no-default-browser-check")
    if (-not [string]::IsNullOrWhiteSpace($Browser.StartupUrl)) {
        $conflictArgs += $Browser.StartupUrl
    }

    $proc = Start-Process -FilePath $Browser.ExePath -ArgumentList $conflictArgs -PassThru
    $proc.EnableRaisingEvents = $true
    $proc.add_Exited({
        if ($null -ne $fileStream) {
            $fileStream.Close()
            $fileStream.Dispose()
        }
        Start-Sleep -Seconds 1
        if (Test-Path $ProfileDir) {
            Remove-Item -Path $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        $window.Dispatcher.Invoke([Action]{
            Write-GuiLog "Profile lock released and conflict folder wiped."
        })
    }.GetNewClosure())
}

# --- Execute Button Click ---
$btnExecute.Add_Click({
    $browser = Get-SelectedBrowserInfo
    if ($null -eq $browser) {
        [System.Windows.MessageBox]::Show("Selected browser executable was not found on this PC.", "Browser Missing", "OK", "Error") | Out-Null
        return
    }

    $rawName = $txtSessionName.Text
    if ([string]::IsNullOrWhiteSpace($rawName)) {
        Update-DefaultName
        $rawName = $txtSessionName.Text
    }
    $safeName = $rawName -replace '[\\/:*?"<>|]', '_'
    $targetProfileDir = Join-Path $baseTempDir $safeName

    if ($rbProfileConflict.IsChecked) {
        Invoke-ProfileConflictAsync -Browser $browser -ProfileDir $targetProfileDir
        Update-DefaultName
        return
    }

    $flags = @("--no-first-run", "--no-default-browser-check")
    if ($rbPrivate.IsChecked) {
        $flags += $browser.PrivateFlag
    }

    $uaString = "Mozilla/5.0 (X11; CrOS aarch64 145.0.0.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36"
    $uaFlag = "--user-agent=" + $quote + $uaString + $quote
    $userDataArg = "--user-data-dir=" + $quote + $targetProfileDir + $quote

    if ($rbCleanDirect.IsChecked) {
        Invoke-IsolatedBrowserAsync -Browser $browser -ProfileDir $targetProfileDir -FlagList $flags -AutoClean $chkAutoClean.IsChecked
    }
    elseif ($rbCleanShortcut.IsChecked) {
        $flags += "--disable-extensions"
        if (-not [string]::IsNullOrWhiteSpace($browser.StartupUrl)) { $flags += $browser.StartupUrl }
        $scArgs = (@($userDataArg) + $flags) -join " "
        New-BrowserTestShortcut -Browser $browser -ShortcutName $safeName -Arguments $scArgs
    }
    elseif ($rbConflictDirect.IsChecked) {
        $flags += @("--disable-gpu", "--enable-logging", "--v=1", $uaFlag)
        Invoke-IsolatedBrowserAsync -Browser $browser -ProfileDir $targetProfileDir -FlagList $flags -AutoClean $chkAutoClean.IsChecked
    }
    elseif ($rbConflictShortcut.IsChecked) {
        $flags += @("--disable-gpu", "--enable-logging", "--v=1", $uaFlag)
        if (-not [string]::IsNullOrWhiteSpace($browser.StartupUrl)) { $flags += $browser.StartupUrl }
        $scArgs = (@($userDataArg) + $flags) -join " "
        New-BrowserTestShortcut -Browser $browser -ShortcutName $safeName -Arguments $scArgs
    }

    Update-DefaultName
})

# --- One-Click Wipe Button Click ---
$btnWipe.Add_Click({
    $confirm = [System.Windows.MessageBox]::Show(
        "This will close all active BrowserTestEnv windows, delete temporary profile folders, and remove test shortcuts on your Desktop.`n`nProceed?",
        "Confirm One-Click Wipe",
        "YesNo",
        "Warning"
    )
    if ($confirm -ne "Yes") {
        Write-GuiLog "One-Click Wipe canceled."
        return
    }

    $testProcs = Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe' OR Name = 'msedge.exe'" | Where-Object {
        $_.CommandLine -like "*BrowserTestEnv*"
    }
    foreach ($proc in $testProcs) {
        Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 1

    if (Test-Path $baseTempDir) {
        Remove-Item -Path $baseTempDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-GuiLog "Deleted temporary profile root: $baseTempDir"
    } else {
        Write-GuiLog "No temporary profile folders found."
    }

    $wshShell = New-Object -ComObject WScript.Shell
    $shortcuts = Get-ChildItem -Path $desktopPath -Filter "*.lnk" -ErrorAction SilentlyContinue
    $removedCount = 0
    foreach ($lnk in $shortcuts) {
        $sc = $wshShell.CreateShortcut($lnk.FullName)
        if ($sc.Arguments -like "*BrowserTestEnv*") {
            Remove-Item -Path $lnk.FullName -Force -ErrorAction SilentlyContinue
            Write-GuiLog "Removed test shortcut: $($lnk.Name)"
            $removedCount++
        }
    }

    Write-GuiLog "One-Click Wipe finished ($removedCount shortcut(s) removed)."
})

Write-GuiLog "Ready. Select a browser, scenario, and name above."
$window.ShowDialog() | Out-Null
