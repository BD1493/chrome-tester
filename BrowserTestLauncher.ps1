<#
.SYNOPSIS
    Multi-Browser Environment & Conflict Testing Utility (GUI Edition)
.DESCRIPTION
    Provides a Windows Forms graphical interface for launching isolated Chrome, Edge,
    or Bing sessions (Normal or Incognito/InPrivate), creating custom Desktop shortcuts,
    simulating extension/platform and profile lock/corruption conflicts, and wiping all
    test artifacts in one click.
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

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

# Track active file locks from Profile Conflict tests so One-Click Wipe can release them cleanly
$script:activeLocks = New-Object System.Collections.ArrayList

function Get-BrowserConfig {
    param ([string]$Selection)

    switch ($Selection) {
        "Google Chrome" {
            if (-not $chromePath) {
                [System.Windows.Forms.MessageBox]::Show("Google Chrome was not found on this PC.", "Browser Missing", "OK", "Warning") | Out-Null
                return $null
            }
            return @{
                Name        = "Chrome"
                ExePath     = $chromePath
                PrivateFlag = "--incognito"
                StartupUrl  = ""
            }
        }
        "Microsoft Edge" {
            if (-not $edgePath) {
                [System.Windows.Forms.MessageBox]::Show("Microsoft Edge was not found on this PC.", "Browser Missing", "OK", "Warning") | Out-Null
                return $null
            }
            return @{
                Name        = "Edge"
                ExePath     = $edgePath
                PrivateFlag = "--inprivate"
                StartupUrl  = ""
            }
        }
        "Bing Search Session" {
            $chosenExe = if ($edgePath) { $edgePath } elseif ($chromePath) { $chromePath } else { $null }
            if (-not $chosenExe) {
                [System.Windows.Forms.MessageBox]::Show("Neither Microsoft Edge nor Google Chrome was found on this PC.", "Browser Missing", "OK", "Warning") | Out-Null
                return $null
            }
            $isEdge = $chosenExe -like "*msedge.exe"
            return @{
                Name        = "Bing"
                ExePath     = $chosenExe
                PrivateFlag = if ($isEdge) { "--inprivate" } else { "--incognito" }
                StartupUrl  = "https://www.bing.com"
            }
        }
    }
}

function Get-SanitizedName {
    param (
        [string]$RawText,
        [string]$Prefix
    )
    if ([string]::IsNullOrWhiteSpace($RawText)) {
        $RawText = "${Prefix}_" + (Get-Date -Format "HHmmss")
    }
    return ($RawText.Trim() -replace '[\\/:*?"<>|]', '_')
}

function New-DesktopTestShortcut {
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
    return $shortcutFile
}

function Start-AutoCleanWatcher {
    param (
        [string]$ExePath,
        [string[]]$Arguments,
        [string]$ProfileDir,
        [System.Windows.Forms.Label]$StatusLabel
    )
    $StatusLabel.Text = "Status: Running isolated session (auto-clean active)..."
    Start-Process -FilePath $ExePath -ArgumentList $Arguments

    # Monitor processes using this specific profile directory via a non-blocking WinForms Timer
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 2000
    $timer.Tag = @{
        Dir         = $ProfileDir
        Label       = $StatusLabel
        StartedSeen = $false
    }
    $timer.Add_Tick({
        param($sender, $e)
        $state = $sender.Tag
        $dirPattern = "*" + [System.IO.Path]::GetFileName($state.Dir) + "*"
        $running = Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe' OR Name = 'msedge.exe'" -ErrorAction SilentlyContinue | Where-Object {
            $_.CommandLine -like $dirPattern
        }

        if ($running) {
            $state.StartedSeen = $true
        } elseif ($state.StartedSeen) {
            $sender.Stop()
            $sender.Dispose()
            Start-Sleep -Milliseconds 600
            if (Test-Path $state.Dir) {
                Remove-Item -Path $state.Dir -Recurse -Force -ErrorAction SilentlyContinue
            }
            $state.Label.Text = "Status: Session closed & temporary profile wiped cleanly."
        }
    })
    $timer.Start()
}

# --- Build Windows Forms GUI ---
$form = New-Object System.Windows.Forms.Form
$form.Text = "Multi-Browser Environment & Conflict Testing Utility"
$form.Size = New-Object System.Drawing.Size(540, 565)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)
$form.BackColor = [System.Drawing.Color]::FromArgb(245, 247, 250)

# Header Banner
$headerPanel = New-Object System.Windows.Forms.Panel
$headerPanel.Dock = "Top"
$headerPanel.Height = 58
$headerPanel.BackColor = [System.Drawing.Color]::FromArgb(24, 34, 48)
$form.Controls.Add($headerPanel)

$titleLabel = New-Object System.Windows.Forms.Label
$titleLabel.Text = "Browser Environment & Conflict Testing Utility"
$titleLabel.ForeColor = [System.Drawing.Color]::White
$titleLabel.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 12)
$titleLabel.AutoSize = $true
$titleLabel.Location = New-Object System.Drawing.Point(16, 10)
$headerPanel.Controls.Add($titleLabel)

$subLabel = New-Object System.Windows.Forms.Label
$subLabel.Text = "Isolated sessions, custom shortcuts, platform/extension & profile conflict tests"
$subLabel.ForeColor = [System.Drawing.Color]::FromArgb(180, 195, 215)
$subLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$subLabel.AutoSize = $true
$subLabel.Location = New-Object System.Drawing.Point(17, 34)
$headerPanel.Controls.Add($subLabel)

# Group 1: Target & Session Configuration
$grpConfig = New-Object System.Windows.Forms.GroupBox
$grpConfig.Text = "1. Target Browser & Session Settings"
$grpConfig.Location = New-Object System.Drawing.Point(16, 70)
$grpConfig.Size = New-Object System.Drawing.Size(492, 165)
$grpConfig.BackColor = [System.Drawing.Color]::White
$form.Controls.Add($grpConfig)

$lblBrowser = New-Object System.Windows.Forms.Label
$lblBrowser.Text = "Target Browser:"
$lblBrowser.Location = New-Object System.Drawing.Point(15, 28)
$lblBrowser.AutoSize = $true
$grpConfig.Controls.Add($lblBrowser)

$cmbBrowser = New-Object System.Windows.Forms.ComboBox
$cmbBrowser.Location = New-Object System.Drawing.Point(155, 25)
$cmbBrowser.Size = New-Object System.Drawing.Size(318, 24)
$cmbBrowser.DropDownStyle = "DropDownList"
[void]$cmbBrowser.Items.Add("Google Chrome")
[void]$cmbBrowser.Items.Add("Microsoft Edge")
[void]$cmbBrowser.Items.Add("Bing Search Session")
$cmbBrowser.SelectedIndex = 0
$grpConfig.Controls.Add($cmbBrowser)

$lblName = New-Object System.Windows.Forms.Label
$lblName.Text = "Profile / Shortcut Name:"
$lblName.Location = New-Object System.Drawing.Point(15, 64)
$lblName.AutoSize = $true
$grpConfig.Controls.Add($lblName)

$txtName = New-Object System.Windows.Forms.TextBox
$txtName.Location = New-Object System.Drawing.Point(155, 61)
$txtName.Size = New-Object System.Drawing.Size(235, 24)
$txtName.Text = "ChromeTest_" + (Get-Date -Format "HHmmss")
$grpConfig.Controls.Add($txtName)

$btnRefreshName = New-Object System.Windows.Forms.Button
$btnRefreshName.Text = "New Name"
$btnRefreshName.Location = New-Object System.Drawing.Point(396, 60)
$btnRefreshName.Size = New-Object System.Drawing.Size(77, 26)
$btnRefreshName.Add_Click({
    $prefix = switch ($cmbBrowser.SelectedItem.ToString()) {
        "Google Chrome"       { "ChromeTest" }
        "Microsoft Edge"      { "EdgeTest" }
        "Bing Search Session" { "BingTest" }
    }
    $txtName.Text = "${prefix}_" + (Get-Date -Format "HHmmss")
})
$grpConfig.Controls.Add($btnRefreshName)

$cmbBrowser.Add_SelectedIndexChanged({
    $prefix = switch ($cmbBrowser.SelectedItem.ToString()) {
        "Google Chrome"       { "ChromeTest" }
        "Microsoft Edge"      { "EdgeTest" }
        "Bing Search Session" { "BingTest" }
    }
    $txtName.Text = "${prefix}_" + (Get-Date -Format "HHmmss")
})

$lblMode = New-Object System.Windows.Forms.Label
$lblMode.Text = "Window Mode:"
$lblMode.Location = New-Object System.Drawing.Point(15, 100)
$lblMode.AutoSize = $true
$grpConfig.Controls.Add($lblMode)

$rbNormal = New-Object System.Windows.Forms.RadioButton
$rbNormal.Text = "Normal Window"
$rbNormal.Location = New-Object System.Drawing.Point(155, 98)
$rbNormal.AutoSize = $true
$rbNormal.Checked = $true
$grpConfig.Controls.Add($rbNormal)

$rbPrivate = New-Object System.Windows.Forms.RadioButton
$rbPrivate.Text = "Incognito / InPrivate"
$rbPrivate.Location = New-Object System.Drawing.Point(290, 98)
$rbPrivate.AutoSize = $true
$grpConfig.Controls.Add($rbPrivate)

$chkAutoClean = New-Object System.Windows.Forms.CheckBox
$chkAutoClean.Text = "Auto-delete temporary profile folder when browser closes (Direct Launch)"
$chkAutoClean.Location = New-Object System.Drawing.Point(15, 130)
$chkAutoClean.AutoSize = $true
$chkAutoClean.Checked = $true
$grpConfig.Controls.Add($chkAutoClean)

# Group 2: Clean & Conflict Test Launch Actions
$grpActions = New-Object System.Windows.Forms.GroupBox
$grpActions.Text = "2. Launch Test Environments or Create Desktop Shortcuts"
$grpActions.Location = New-Object System.Drawing.Point(16, 245)
$grpActions.Size = New-Object System.Drawing.Size(492, 185)
$grpActions.BackColor = [System.Drawing.Color]::White
$form.Controls.Add($grpActions)

function Get-CurrentTestContext {
    $browser = Get-BrowserConfig -Selection $cmbBrowser.SelectedItem.ToString()
    if ($null -eq $browser) { return $null }

    $safeName = Get-SanitizedName -RawText $txtName.Text -Prefix "$($browser.Name)Test"
    $txtName.Text = $safeName
    $profileDir = Join-Path $baseTempDir $safeName

    $baseFlags = @("--no-first-run", "--no-default-browser-check")
    if ($rbPrivate.Checked) {
        $baseFlags += $browser.PrivateFlag
    }

    return @{
        Browser    = $browser
        SafeName   = $safeName
        ProfileDir = $profileDir
        BaseFlags  = $baseFlags
    }
}

# Row 1: Clean Profile
$btnCleanLaunch = New-Object System.Windows.Forms.Button
$btnCleanLaunch.Text = "Direct Launch: Clean Profile"
$btnCleanLaunch.Location = New-Object System.Drawing.Point(15, 28)
$btnCleanLaunch.Size = New-Object System.Drawing.Size(225, 38)
$btnCleanLaunch.BackColor = [System.Drawing.Color]::FromArgb(232, 242, 254)
$btnCleanLaunch.Add_Click({
    $ctx = Get-CurrentTestContext
    if ($null -eq $ctx) { return }

    $userDataArg = "--user-data-dir=" + $quote + $ctx.ProfileDir + $quote
    $allArgs = @($userDataArg) + $ctx.BaseFlags
    if (-not [string]::IsNullOrWhiteSpace($ctx.Browser.StartupUrl)) {
        $allArgs += $ctx.Browser.StartupUrl
    }

    if ($chkAutoClean.Checked) {
        Start-AutoCleanWatcher -ExePath $ctx.Browser.ExePath -Arguments $allArgs -ProfileDir $ctx.ProfileDir -StatusLabel $lblStatus
    } else {
        Start-Process -FilePath $ctx.Browser.ExePath -ArgumentList $allArgs
        $lblStatus.Text = "Status: Launched $($ctx.Browser.Name) ($($ctx.SafeName))."
    }
})
$grpActions.Controls.Add($btnCleanLaunch)

$btnCleanShortcut = New-Object System.Windows.Forms.Button
$btnCleanShortcut.Text = "Create Shortcut: Clean (No Ext)"
$btnCleanShortcut.Location = New-Object System.Drawing.Point(252, 28)
$btnCleanShortcut.Size = New-Object System.Drawing.Size(225, 38)
$btnCleanShortcut.Add_Click({
    $ctx = Get-CurrentTestContext
    if ($null -eq $ctx) { return }

    $flags = $ctx.BaseFlags + @("--disable-extensions")
    if (-not [string]::IsNullOrWhiteSpace($ctx.Browser.StartupUrl)) {
        $flags += $ctx.Browser.StartupUrl
    }
    $userDataArg = "--user-data-dir=" + $quote + $ctx.ProfileDir + $quote
    $scArgs = (@($userDataArg) + $flags) -join " "
    $path = New-DesktopTestShortcut -Browser $ctx.Browser -ShortcutName $ctx.SafeName -Arguments $scArgs
    $lblStatus.Text = "Status: Created shortcut '$($ctx.SafeName).lnk' on Desktop."
    [System.Windows.Forms.MessageBox]::Show("Desktop shortcut created:`n$path", "Shortcut Created", "OK", "Information") | Out-Null
})
$grpActions.Controls.Add($btnCleanShortcut)

# Row 2: Extension & Platform Conflict Mode
$uaString = "Mozilla/5.0 (X11; CrOS aarch64 145.0.0.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36"
$uaFlag = "--user-agent=" + $quote + $uaString + $quote

$btnConflictLaunch = New-Object System.Windows.Forms.Button
$btnConflictLaunch.Text = "Direct Launch: Ext/Platform Conflict"
$btnConflictLaunch.Location = New-Object System.Drawing.Point(15, 78)
$btnConflictLaunch.Size = New-Object System.Drawing.Size(225, 38)
$btnConflictLaunch.BackColor = [System.Drawing.Color]::FromArgb(254, 243, 226)
$btnConflictLaunch.Add_Click({
    $ctx = Get-CurrentTestContext
    if ($null -eq $ctx) { return }

    $flags = $ctx.BaseFlags + @("--disable-gpu", "--enable-logging", "--v=1", $uaFlag)
    $userDataArg = "--user-data-dir=" + $quote + $ctx.ProfileDir + $quote
    $allArgs = @($userDataArg) + $flags
    if (-not [string]::IsNullOrWhiteSpace($ctx.Browser.StartupUrl)) {
        $allArgs += $ctx.Browser.StartupUrl
    }

    if ($chkAutoClean.Checked) {
        Start-AutoCleanWatcher -ExePath $ctx.Browser.ExePath -Arguments $allArgs -ProfileDir $ctx.ProfileDir -StatusLabel $lblStatus
    } else {
        Start-Process -FilePath $ctx.Browser.ExePath -ArgumentList $allArgs
        $lblStatus.Text = "Status: Launched $($ctx.Browser.Name) in Ext/Platform Conflict mode."
    }
})
$grpActions.Controls.Add($btnConflictLaunch)

$btnConflictShortcut = New-Object System.Windows.Forms.Button
$btnConflictShortcut.Text = "Create Shortcut: Ext/Platform Conflict"
$btnConflictShortcut.Location = New-Object System.Drawing.Point(252, 78)
$btnConflictShortcut.Size = New-Object System.Drawing.Size(225, 38)
$btnConflictShortcut.Add_Click({
    $ctx = Get-CurrentTestContext
    if ($null -eq $ctx) { return }

    $flags = $ctx.BaseFlags + @("--disable-gpu", "--enable-logging", "--v=1", $uaFlag)
    if (-not [string]::IsNullOrWhiteSpace($ctx.Browser.StartupUrl)) {
        $flags += $ctx.Browser.StartupUrl
    }
    $userDataArg = "--user-data-dir=" + $quote + $ctx.ProfileDir + $quote
    $scArgs = (@($userDataArg) + $flags) -join " "
    $path = New-DesktopTestShortcut -Browser $ctx.Browser -ShortcutName $ctx.SafeName -Arguments $scArgs
    $lblStatus.Text = "Status: Created conflict shortcut '$($ctx.SafeName).lnk'."
    [System.Windows.Forms.MessageBox]::Show("Conflict shortcut created:`n$path", "Shortcut Created", "OK", "Information") | Out-Null
})
$grpActions.Controls.Add($btnConflictShortcut)

# Row 3: Local Profile Lock & Corrupt JSON Conflict Test
$btnProfileConflict = New-Object System.Windows.Forms.Button
$btnProfileConflict.Text = "Direct Launch: Local Profile Conflict Test (Lockfile + Corrupt Preferences)"
$btnProfileConflict.Location = New-Object System.Drawing.Point(15, 128)
$btnProfileConflict.Size = New-Object System.Drawing.Size(462, 38)
$btnProfileConflict.BackColor = [System.Drawing.Color]::FromArgb(253, 235, 235)
$btnProfileConflict.Add_Click({
    $ctx = Get-CurrentTestContext
    if ($null -eq $ctx) { return }

    $defaultSubDir = Join-Path $ctx.ProfileDir "Default"
    New-Item -Path $defaultSubDir -ItemType Directory -Force | Out-Null

    # Write malformed JSON to simulate corrupted Preferences
    $prefFile = Join-Path $defaultSubDir "Preferences"
    Set-Content -Path $prefFile -Value "{CORRUPTED_PROFILE_SIMULATION_DATA" -Force

    # Acquire exclusive lock on lockfile
    $lockPath = Join-Path $ctx.ProfileDir "lockfile"
    try {
        $fs = [System.IO.File]::Open($lockPath, [System.IO.FileMode]::OpenOrCreate, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        [void]$script:activeLocks.Add($fs)
    } catch {
        [System.Windows.Forms.MessageBox]::Show("Could not acquire test lockfile: $_", "Lock Error", "OK", "Error") | Out-Null
        return
    }

    $userDataArg = "--user-data-dir=" + $quote + $ctx.ProfileDir + $quote
    $conflictArgs = @($userDataArg, "--no-first-run", "--no-default-browser-check")
    if (-not [string]::IsNullOrWhiteSpace($ctx.Browser.StartupUrl)) {
        $conflictArgs += $ctx.Browser.StartupUrl
    }

    Start-Process -FilePath $ctx.Browser.ExePath -ArgumentList $conflictArgs
    $lblStatus.Text = "Status: Profile conflict active ($($ctx.SafeName)). Use Wipe to release lock."
})
$grpActions.Controls.Add($btnProfileConflict)

# Group 3: One-Click Wipe
$btnWipe = New-Object System.Windows.Forms.Button
$btnWipe.Text = "ONE-CLICK WIPE: Close Test Windows, Delete Profiles & Remove Test Shortcuts"
$btnWipe.Location = New-Object System.Drawing.Point(16, 442)
$btnWipe.Size = New-Object System.Drawing.Size(492, 42)
$btnWipe.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9.5)
$btnWipe.BackColor = [System.Drawing.Color]::FromArgb(217, 48, 37)
$btnWipe.ForeColor = [System.Drawing.Color]::White
$btnWipe.FlatStyle = "Flat"
$btnWipe.Add_Click({
    $confirm = [System.Windows.Forms.MessageBox]::Show(
        "This will close all active test browser windows, release any simulated profile locks, delete all temporary profiles in BrowserTestEnv, and remove test shortcuts from your Desktop.`n`nProceed?",
        "Confirm One-Click Wipe",
        "YesNo",
        "Warning"
    )
    if ($confirm -ne "Yes") { return }

    # 1. Release any held file locks
    foreach ($stream in $script:activeLocks) {
        try {
            $stream.Close()
            $stream.Dispose()
        } catch {}
    }
    $script:activeLocks.Clear()

    # 2. Terminate only Chrome/Edge processes running inside BrowserTestEnv
    $testProcs = Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe' OR Name = 'msedge.exe'" -ErrorAction SilentlyContinue | Where-Object {
        $_.CommandLine -like "*BrowserTestEnv*"
    }
    foreach ($proc in $testProcs) {
        Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Milliseconds 800

    # 3. Delete temporary profile directory
    if (Test-Path $baseTempDir) {
        Remove-Item -Path $baseTempDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    # 4. Remove Desktop shortcuts pointing to BrowserTestEnv
    $removedShortcuts = 0
    $wshShell = New-Object -ComObject WScript.Shell
    $shortcuts = Get-ChildItem -Path $desktopPath -Filter "*.lnk" -ErrorAction SilentlyContinue
    foreach ($lnk in $shortcuts) {
        $sc = $wshShell.CreateShortcut($lnk.FullName)
        if ($sc.Arguments -like "*BrowserTestEnv*") {
            Remove-Item -Path $lnk.FullName -Force -ErrorAction SilentlyContinue
            $removedShortcuts++
        }
    }

    $lblStatus.Text = "Status: Wipe complete ($removedShortcuts shortcut(s) removed, temp data deleted)."
    [System.Windows.Forms.MessageBox]::Show("All test processes, temporary profiles, and $removedShortcuts test shortcut(s) have been wiped.", "Wipe Complete", "OK", "Information") | Out-Null
})
$form.Controls.Add($btnWipe)

# Status Bar
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "Status: Ready."
$lblStatus.Location = New-Object System.Drawing.Point(16, 496)
$lblStatus.Size = New-Object System.Drawing.Size(492, 22)
$lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(70, 80, 95)
$form.Controls.Add($lblStatus)

$form.Add_FormClosing({
    foreach ($stream in $script:activeLocks) {
        try {
            $stream.Close()
            $stream.Dispose()
        } catch {}
    }
})

[void]$form.ShowDialog()
