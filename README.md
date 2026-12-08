# Chrome Environment & Extension Test Launcher

An interactive PowerShell utility for Windows that creates isolated Google Chrome testing environments, custom Desktop shortcuts, and platform-conflict simulations without affecting your primary browser profile.

## Features

* **Isolated Sessions (`--user-data-dir`):** Keeps test cookies, cache, and preferences completely separate from your main Chrome profile inside `%TEMP%\ChromeTestEnv`.
* **Normal & Incognito Modes:** Choose whether to launch standard isolated sessions or `--incognito` windows.
* **Custom Naming & Shortcuts:** Launch temporary sessions directly (with optional auto-delete on exit) or generate named Desktop `.lnk` shortcuts for repeated testing.
* **Platform & Extension Conflict Simulation:** Tests how extensions and web apps behave under mismatched environment flags (such as spoofing a ChromeOS `aarch64` User-Agent on Windows with `--disable-gpu` and verbose logging enabled).
* **One-Click Wipe:** Safely terminates only active test instances and removes all generated temporary profile folders and test shortcuts.

## Prerequisites

* Windows 10 or Windows 11
* PowerShell 5.1 or PowerShell 7+
* Google Chrome installed at the default path (`C:\Program Files\Google\Chrome\Application\chrome.exe`)

## Usage

1. Clone or download this repository to your local machine.
2. Open **PowerShell** and navigate to the script directory:
   ```powershell
   cd path\(\to\repo \%\%\)MAGIT_PARSER_PROTECT%%   ```
3. If your system blocks unsigned local scripts, allow script execution for your current PowerShell session only:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
   ```
4. Run the launcher:
   ```powershell
   .\ChromeTestLauncher.ps1
   ```

## Menu Options

| Option | Action | Description |
| :--- | :--- | :--- |
| **1** | Direct Launch (Clean) | Opens an isolated Normal or Incognito window with no shortcut created and optional auto-cleanup on close. |
| **2** | Create Shortcut (Clean) | Creates a named Desktop shortcut configured with `--disable-extensions` and an isolated profile path. |
| **3** | Direct Launch (Conflict Mode) | Launches an isolated session spoofing a ChromeOS User-Agent (`CrOS aarch64`) with `--disable-gpu` and `--enable-logging`. |
| **4** | Create Shortcut (Conflict Mode) | Saves the platform-conflict flag configuration as a reusable Desktop shortcut. |
| **5** | One-Click Wipe | Closes running test windows, deletes `%TEMP%\ChromeTestEnv`, and prompts to remove generated Desktop shortcuts. |

## Disclaimer

This tool is intended for legitimate local software testing, browser troubleshooting, and extension compatibility debugging on personal machines. Note that local browser flags and Incognito mode do not hide network traffic from routers, ISPs, or enterprise network monitoring, and administrator policies (`chrome://policy`) on managed devices override user-level command-line flags.
