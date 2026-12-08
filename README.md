# Multi-Browser Environment & Conflict Testing Utility

A lightweight, interactive Windows Forms (GUI) utility built in PowerShell for launching isolated **Google Chrome**, **Microsoft Edge**, and **Bing** testing environments, creating custom Desktop shortcuts, simulating extension/platform and profile conflicts, and cleaning up all test data in one click.

---

## Repository Folder Structure

Keep both scripts in the same directory so the `.bat` launcher can locate the PowerShell GUI automatically:

```text
Browser-Environment-Test-Utility/
├── BrowserTestLauncher.bat    # Double-click launcher (bypasses execution policy & hides console)
├── BrowserTestLauncher.ps1    # Main Windows Forms GUI & browser testing logic
└── README.md                  # Project documentation & usage guide
```

*(Note: When running tests, the tool creates temporary profile directories inside `%TEMP%\BrowserTestEnv\<SessionName>` and optionally places `.lnk` shortcuts on your Desktop. Both are automatically tracked and removed by the One-Click Wipe feature.)*

---

## Key Features

* **Multi-Browser & Bing Support:** Switch between **Google Chrome** (`chrome.exe`), **Microsoft Edge** (`msedge.exe`), or a **Bing Search Session** (`https://bing.com`) from a single dropdown.
* **Complete Profile Isolation (`--user-data-dir`):** Every test session runs in its own temporary folder inside `%TEMP%\BrowserTestEnv`, keeping your personal bookmarks, extensions, cookies, and logins completely untouched.
* **Custom Naming & Renaming:** Automatically generates timestamped session names (e.g., `ChromeTest_143015`) or lets you type any custom name before launching or creating a shortcut.
* **Normal & Private Window Modes:** Choose between a standard window or **Incognito** (`--incognito` for Chrome) / **InPrivate** (`--inprivate` for Edge).
* **Automatic Cleanup Watcher:** When **Auto-delete temporary profile folder when browser closes** is checked on a Direct Launch, a background timer monitors the test process and deletes its temporary folder as soon as you close the browser window.
* **Extension & Platform Conflict Simulation:** Launches sessions or creates shortcuts with mismatched environment flags—spoofing an ARM ChromeOS User-Agent (`CrOS aarch64`) on Windows alongside `--disable-gpu` and verbose logging (`--enable-logging --v=1`)—to test how extensions and web apps react to unexpected platform conditions.
* **Local Profile Conflict Test:** Simulates a corrupted `Default\Preferences` JSON file and holds an exclusive OS file lock on `lockfile` to test how Chrome or Edge handles profile-in-use and corruption recovery dialogs.
* **One-Click Wipe:** Releases any active test file locks, terminates only browser processes linked to `BrowserTestEnv` (leaving your normal browser windows open), deletes `%TEMP%\BrowserTestEnv`, and removes generated test shortcuts from your Desktop.

---

## Prerequisites

* **Operating System:** Windows 10 or Windows 11
* **PowerShell:** PowerShell 5.1 (built into Windows) or PowerShell 7+
* **Browsers:** Google Chrome and/or Microsoft Edge installed in standard `Program Files` paths

---

## How to Use

### Method 1: Double-Click Launcher (Recommended)
1. Download or clone this repository to a folder on your Windows PC.
2. Double-click **`BrowserTestLauncher.bat`**.
3. The graphical window will open immediately without showing a background terminal or triggering execution policy blocks.

### Method 2: Running Directly from PowerShell
1. Open **PowerShell** and navigate to the folder containing the files:
   ```powershell
   cd path\(\to\Browser-\)Environment-Test-Utility
   ```
2. Allow script execution for your current PowerShell session:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
   ```
3. Launch the GUI:
   ```powershell
   .\BrowserTestLauncher.ps1
   ```

---

## Step-by-Step Guide to Each Test Mode

### 1. Configure Your Session (Top Panel)
* **Target Browser:** Pick **Google Chrome**, **Microsoft Edge**, or **Bing Search Session**.
* **Profile / Shortcut Name:** Keep the auto-generated name, click **New Name** for a fresh timestamp, or type your own custom label (invalid filename characters are sanitized automatically).
* **Window Mode:** Select **Normal Window** or **Incognito / InPrivate**.
* **Auto-delete Checkbox:** Leave checked if you want Direct Launch sessions to automatically erase their temporary profile directory upon closing.

### 2. Run a Test or Create a Shortcut (Middle Panel)
* **Direct Launch: Clean Profile**
  * Opens a fresh, isolated browser window with default flags (`--no-first-run`, `--no-default-browser-check`, plus `--incognito`/`--inprivate` if selected).
* **Create Shortcut: Clean (No Ext)**
  * Generates a `.lnk` shortcut on your Desktop pointing to an isolated profile directory with `--disable-extensions` enabled.
* **Direct Launch: Ext/Platform Conflict**
  * Opens an isolated browser window spoofing a ChromeOS ARM User-Agent (`Mozilla/5.0 (X11; CrOS aarch64 145.0.0.0)...`) with `--disable-gpu` and `--enable-logging --v=1` to observe extension compatibility and debug logs (`chrome_debug.log` inside the test profile folder).
* **Create Shortcut: Ext/Platform Conflict**
  * Saves the platform-conflict flag configuration as a reusable Desktop shortcut.
* **Direct Launch: Local Profile Conflict Test**
  * Creates a test profile containing malformed JSON in `Default\Preferences` and locks `lockfile`, then launches the browser against that folder so you can observe profile lock/corruption error dialogs.

### 3. Clean Up Everything (Bottom Button)
* Click **ONE-CLICK WIPE** at any time to close all active test browser instances, release held `lockfile` handles, wipe `%TEMP%\BrowserTestEnv`, and remove any test `.lnk` shortcuts from your Desktop.

---

## Disclaimer

This utility is designed strictly for **local software testing, browser troubleshooting, and extension compatibility debugging on personal computers**.

* **Network Visibility:** Local browser flags, temporary profiles, and Incognito/InPrivate modes only control data saved on your local hard drive. They **do not** hide web traffic from your Wi-Fi router, Internet Service Provider (ISP), visited websites, or network-level monitoring systems.
* **Managed Devices:** On school- or enterprise-managed computers, administrator policies (`chrome://policy` or `edge://policy`) enforced via Windows Registry, Group Policy, or MDM take precedence over user-level command-line flags and shortcuts.
