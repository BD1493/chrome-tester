<#
.SYNOPSIS
    Interactive Multi-Browser (Chrome, Edge, Bing) Environment & Conflict Testing Utility
.DESCRIPTION
    Launches isolated Chrome or Edge test environments (Normal or Incognito/InPrivate),
    supports quick Bing web testing, creates custom Desktop shortcuts, simulates extension/platform
    and profile lock/corruption conflicts, and provides a one-click wipe for all test artifacts.
#>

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

function Select-BrowserTarget {
    Write-Host "`nSelect Target Browser / Mode:" -ForegroundColor Cyan
    Write-Host "  [1] Google Chrome"
    Write-Host "  [2] Microsoft Edge"
    Write-Host "  [3] Bing Search Session (Launches in Edge or Chrome at bing.com)"
    $bChoice = Read-Host "Enter choice (1-3)"

    switch ($bChoice) {
        '1' {
            if (-not $chromePath) {
                Write-Warning "Google Chrome was not found on this PC."
                return $null
            }
            return @{
                Name          = "Chrome"
                ExePath       = $chromePath
                ProcessName   = "chrome"
                PrivateFlag   = "--incognito"
                StartupUrl    = ""
            }
        }
        '2' {
            if (-not $edgePath) {
                Write-Warning "Microsoft Edge was not found on this PC."
                return $null
            }
            return @{
                Name          = "Edge"
                ExePath       = $edgePath
                ProcessName   = "msedge"
                PrivateFlag   = "--inprivate"
                StartupUrl    = ""
            }
        }
        '3' {
            $chosenExe = if ($edgePath) { $edgePath } elseif ($chromePath) { $chromePath } else { $null }
            if (-not $chosenExe) {
                Write-Warning "Neither Microsoft Edge nor Google Chrome was found on this PC."
                return $null
            }
            $isEdge = $chosenExe -like "*msedge.exe"
            return @{
                Name          = "Bing"
                ExePath       = $chosenExe
                ProcessName   = if ($isEdge) { "msedge" } else { "chrome" }
                PrivateFlag   = if ($isEdge) { "--inprivate" } else { "--incognito" }
                StartupUrl    = "https://www.bing.com"
            }
        }
        default {
            Write-Warning "Invalid browser selection."
            return $null
        }
    }
}

function Get-CustomSessionName {
    param ([string]$Prefix)

    $defaultName = "${Prefix}_" + (Get-Date -Format "HHmmss")
    $nameInput = Read-Host "Enter a name for this profile/shortcut (Press Enter for '$defaultName')"
    if ([string]::IsNullOrWhiteSpace($nameInput)) {
        $nameInput = $defaultName
    }

    $renameInput = Read-Host "Current name is '$nameInput'. Type a new name to rename, or press Enter to confirm"
    if (-not [string]::IsNullOrWhiteSpace($renameInput)) {
        $nameInput = $renameInput
    }

    return ($nameInput -replace '[\\/:*?"<>|]', '_')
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

    Write-Host "`n[+] Desktop shortcut created: $shortcutFile" -ForegroundColor Green
}

function Start-IsolatedBrowser {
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

    Write-Host "`n[*] Launching $($Browser.Name)..." -ForegroundColor Cyan
    Write-Host "    Arguments: $($allArgs -join ' ')" -ForegroundColor Gray

    if ($AutoClean) {
        Write-Host "[*] Auto-cleanup enabled: Close the test browser window when finished to wipe its folder." -ForegroundColor Yellow
        Start-Process -FilePath $Browser.ExePath -ArgumentList $allArgs -Wait
        Start-Sleep -Seconds 1
        if (Test-Path $ProfileDir) {
            Remove-Item -Path $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "[+] Temporary profile '$ProfileDir' wiped cleanly." -ForegroundColor Green
        }
    } else {
        Start-Process -FilePath $Browser.ExePath -ArgumentList $allArgs
        Write-Host "[+] $($Browser.Name) launched. Isolated data directory: $ProfileDir" -ForegroundColor Green
    }
}

function Start-ProfileConflictTest {
    param (
        [hashtable]$Browser,
        [string]$ProfileDir
    )

    $defaultSubDir = Join-Path $ProfileDir "Default"
    New-Item -Path $defaultSubDir -ItemType Directory -Force | Out-Null

    # 1. Write malformed JSON into Default\Preferences to simulate profile corruption
    $prefFile = Join-Path $defaultSubDir "Preferences"
    Set-Content -Path $prefFile -Value "{CORRUPTED_PROFILE_SIMULATION_DATA" -Force

    # 2. Hold an exclusive file lock on lockfile to trigger a profile-in-use collision
    $lockPath = Join-Path $ProfileDir "lockfile"
    $fileStream = $null

    try {
        $fileStream = [System.IO.File]::Open($lockPath, [System.IO.FileMode]::OpenOrCreate, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
        Write-Host "`n[*] Simulating corrupted Preferences & locked profile directory for $($Browser.Name)..." -ForegroundColor Yellow
        Write-Host "[*] Close the browser dialog/window when done to release the lock and clean up." -ForegroundColor Yellow

        $userDataArg = "--user-data-dir=" + $quote + $ProfileDir + $quote
        $conflictArgs = @($userDataArg, "--no-first-run", "--no-default-browser-check")
        if (-not [string]::IsNullOrWhiteSpace($Browser.StartupUrl)) {
            $conflictArgs += $Browser.StartupUrl
        }

        Start-Process -FilePath $Browser.ExePath -ArgumentList $conflictArgs -Wait
    }
    finally {
        if ($null -ne $fileStream) {
            $fileStream.Close()
            $fileStream.Dispose()
        }
        Start-Sleep -Seconds 1
        if (Test-Path $ProfileDir) {
            Remove-Item -Path $ProfileDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        Write-Host "[+] File lock released and conflict test profile wiped." -ForegroundColor Green
    }
}

function Clear-AllTestArtifacts {
    Write-Host "`n[!] Preparing to wipe all test browser profiles and shortcuts..." -ForegroundColor Yellow
    $confirm = Read-Host "Close all active test windows and delete all test data? (Y/N)"
    if ($confirm -notmatch '^[Yy]$') {
        Write-Host "[-] Wipe canceled." -ForegroundColor DarkGray
        return
    }

    # Stop only Chrome/Edge processes running inside BrowserTestEnv
    $testProcs = Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe' OR Name = 'msedge.exe'" | Where-Object {
        $_.CommandLine -like "*BrowserTestEnv*"
    }
    foreach ($proc in $testProcs) {
        Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Seconds 1

    # Remove all temporary profile directories
    if (Test-Path $baseTempDir) {
        Remove-Item -Path $baseTempDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "[+] Deleted temporary profile directory: $baseTempDir" -ForegroundColor Green
    } else {
        Write-Host "[-] No temporary profile directories found." -ForegroundColor DarkGray
    }

    # Scan Desktop for shortcuts pointing to BrowserTestEnv
    $wshShell = New-Object -ComObject WScript.Shell
    $shortcuts = Get-ChildItem -Path $desktopPath -Filter "*.lnk" -ErrorAction SilentlyContinue
    foreach ($lnk in $shortcuts) {
        $sc = $wshShell.CreateShortcut($lnk.FullName)
        if ($sc.Arguments -like "*BrowserTestEnv*") {
            $delChoice = Read-Host "Found test shortcut '$($lnk.Name)'. Delete it? (Y/N)"
            if ($delChoice -match '^[Yy]$') {
                Remove-Item -Path $lnk.FullName -Force -ErrorAction SilentlyContinue
                Write-Host "[+] Deleted shortcut: $($lnk.Name)" -ForegroundColor Green
            }
        }
    }
    Write-Host "[+] One-click wipe finished." -ForegroundColor Green
}

# --- Main Interactive Menu ---
do {
    Clear-Host
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host "   Multi-Browser Environment & Conflict Testing Utility   " -ForegroundColor Cyan
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host "1. Direct Launch: Clean Profile (Normal or Incognito/InPrivate) [No Shortcut]"
    Write-Host "2. Create Shortcut: Clean Profile (Extensions Disabled)"
    Write-Host "3. Direct Launch: Extension & Platform Conflict Mode [No Shortcut]"
    Write-Host "4. Create Shortcut: Extension & Platform Conflict Mode"
    Write-Host "5. Direct Launch: Local Profile Conflict Test (Lock & Corrupt JSON)"
    Write-Host "6. One-Click Wipe: Delete All Test Profiles & Shortcuts"
    Write-Host "7. Exit"
    Write-Host "==========================================================" -ForegroundColor Cyan

    $choice = Read-Host "Select an option (1-7)"

    if ($choice -in @('1','2','3','4','5')) {
        $selectedBrowser = Select-BrowserTarget
        if ($null -eq $selectedBrowser) {
            Pause
            continue
        }

        $safeName = Get-CustomSessionName -Prefix "$($selectedBrowser.Name)Test"
        $targetProfileDir = Join-Path $baseTempDir $safeName

        if ($choice -eq '5') {
            Start-ProfileConflictTest -Browser $selectedBrowser -ProfileDir $targetProfileDir
            Pause
            continue
        }

        # Ask Normal vs Incognito/InPrivate
        $modeInput = Read-Host "Choose mode: [N]ormal or [I]ncognito / InPrivate"
        $isPrivate = $modeInput -match '^[Ii]'

        $flags = @("--no-first-run", "--no-default-browser-check")
        if ($isPrivate) {
            $flags += $selectedBrowser.PrivateFlag
        }

        # Spoofed CrOS User-Agent string constructed safely without nested backticks
        $uaString = "Mozilla/5.0 (X11; CrOS aarch64 145.0.0.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/145.0.0.0 Safari/537.36"
        $uaFlag = "--user-agent=" + $quote + $uaString + $quote

        switch ($choice) {
            '1' {
                $autoDel = Read-Host "Auto-delete profile folder when you close the browser? (Y/N)"
                Start-IsolatedBrowser -Browser $selectedBrowser -ProfileDir $targetProfileDir -FlagList $flags -AutoClean ($autoDel -match '^[Yy]$')
                Pause
            }
            '2' {
                $flags += "--disable-extensions"
                if (-not [string]::IsNullOrWhiteSpace($selectedBrowser.StartupUrl)) {
                    $flags += $selectedBrowser.StartupUrl
                }
                $userDataArg = "--user-data-dir=" + $quote + $targetProfileDir + $quote
                $scArgs = (@($userDataArg) + $flags) -join " "
                New-BrowserTestShortcut -Browser $selectedBrowser -ShortcutName $safeName -Arguments $scArgs
                Pause
            }
            '3' {
                $flags += @("--disable-gpu", "--enable-logging", "--v=1", $uaFlag)
                $autoDel = Read-Host "Auto-delete profile folder when you close the browser? (Y/N)"
                Start-IsolatedBrowser -Browser $selectedBrowser -ProfileDir $targetProfileDir -FlagList $flags -AutoClean ($autoDel -match '^[Yy]$')
                Pause
            }
            '4' {
                $flags += @("--disable-gpu", "--enable-logging", "--v=1", $uaFlag)
                if (-not [string]::IsNullOrWhiteSpace($selectedBrowser.StartupUrl)) {
                    $flags += $selectedBrowser.StartupUrl
                }
                $userDataArg = "--user-data-dir=" + $quote + $targetProfileDir + $quote
                $scArgs = (@($userDataArg) + $flags) -join " "
                New-BrowserTestShortcut -Browser $selectedBrowser -ShortcutName $safeName -Arguments $scArgs
                Pause
            }
        }
    }
    elseif ($choice -eq '6') {
        Clear-AllTestArtifacts
        Pause
    }
} while ($choice -ne '7')
